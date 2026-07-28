import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth_config.dart';
import '../../core/providers.dart';

/// Kalıcı kimlik sağlayıcıları.
enum AuthMethod { apple, google, email }

/// Kimlik işlemlerinin sonucu. Arayüz her durumu ayrı ele alır — özellikle
/// [identityTaken], "zaten hesabın var, giriş yap" akışını tetikler.
enum AuthOutcome {
  success,

  /// İşlem KOD ADIMI OLMADAN tamamlandı. Sunucuda e-posta onayı kapalıysa
  /// (GoTrue `MAILER_AUTOCONFIRM`) `updateUser(email:)` adresi anında bağlar;
  /// kod ne üretilir ne gönderilir. Bu durumda kod ekranını açmak kullanıcıyı
  /// asla gelmeyecek bir e-postayı beklemeye mahkûm eder.
  completedWithoutCode,

  /// Kullanıcı sağlayıcı ekranını kapattı — hata değil, sessizce geç.
  cancelled,

  /// Kimlik (Apple/Google hesabı ya da e-posta) BAŞKA bir kullanıcıya bağlı.
  /// Bağlama akışında: kullanıcının zaten hesabı var → girişe yönlendir.
  identityTaken,

  /// Bu e-postayla kayıtlı hesap yok (yalnız giriş akışında).
  noAccount,

  /// Kod yanlış ya da süresi dolmuş.
  invalidCode,

  /// Çok sık kod istendi.
  rateLimited,

  /// Sunucuda manuel kimlik bağlama kapalı (Supabase → Auth → Manual linking).
  /// Yapılandırma hatasıdır; kullanıcıya genel hata gösterilir, log'a düşer.
  linkingDisabled,

  /// Çıkarılmak istenen kimlik hesabın TEK giriş yolu. Sunucu da reddeder;
  /// arayüz düğmeyi hiç göstermez ama son söz sunucunundur.
  lastIdentity,

  /// İlk kod doğrulandı ama adres değişikliği HÂLÂ beklemede: sunucuda
  /// `double_confirm_changes` açık, ikinci kod ESKİ adrese gitti.
  needsSecondCode,

  error,
}

/// Supabase hata kodunu arayüzün anlayacağı sonuca çevirir.
///
/// Sınıf dışında: eşleme saf mantıktır ve ağ olmadan sınanabilmelidir —
/// yanlış eşleme kullanıcıyı çıkmaz bir ekranda bırakır (ör. "zaten hesabın
/// var" yerine genel hata göstermek).
AuthOutcome authOutcomeFor({String? code, String? statusCode}) {
  return switch (code) {
    'identity_already_exists' || 'email_exists' => AuthOutcome.identityTaken,
    // shouldCreateUser:false iken kayıtsız adres bu kodlarla döner
    'otp_disabled' ||
    'user_not_found' ||
    'signup_disabled' => AuthOutcome.noAccount,
    'otp_expired' => AuthOutcome.invalidCode,
    'over_email_send_rate_limit' ||
    'over_request_rate_limit' => AuthOutcome.rateLimited,
    'manual_linking_disabled' => AuthOutcome.linkingDisabled,
    'single_identity_not_deletable' => AuthOutcome.lastIdentity,
    // 403 + tanınmayan kod: neredeyse her zaman yanlış/eskimiş doğrulama kodu
    _ => statusCode == '403' ? AuthOutcome.invalidCode : AuthOutcome.error,
  };
}

/// E-posta biçim denetimi. Sunucuya gitmeden önce bariz hataları yakalar;
/// amaç RFC uyumu değil, kullanıcıyı gereksiz bir tur beklemekten kurtarmak.
bool isValidEmail(String value) =>
    RegExp(r'^[^@\s]+@[^@\s.]+\.[^@\s]+$').hasMatch(value.trim());

/// Sağlayıcı girişinden dönen kullanıcı BU ÇAĞRIDA mı yaratıldı?
///
/// `signInWithIdToken`'ın e-posta yolundaki `shouldCreateUser: false`
/// karşılığı YOKTUR: kimlik kayıtlı değilse Supabase sessizce yeni bir
/// kullanıcı açar. "Zaten hesabım var" diyen kullanıcı böylece bomboş bir
/// hesaba düşer ve cihazdaki anonim hesabına bir daha ulaşamaz.
///
/// Ölçüt SUNUCU zaman damgalarıdır; cihaz saati işin içine girmez. Yeni
/// kullanıcıda `created_at` ile `last_sign_in_at` aynı ana düşer; mevcut
/// kullanıcıda araya hesabın ömrü girer (anonim olarak doğup sonradan kimlik
/// bağlamış kullanıcıda bile `created_at` eski kalır).
///
/// Belirsizlikte **false** döner: bu bayrak hesap silmeyi tetiklediği için
/// şüphe hâlinde hiçbir şey yapmamak, gerçek bir hesabı silmekten iyidir.
bool isFreshlySignedUpUser(User user) {
  final lastSignIn = user.lastSignInAt;
  if (lastSignIn == null) return false;
  final created = DateTime.tryParse(user.createdAt);
  final signedIn = DateTime.tryParse(lastSignIn);
  if (created == null || signedIn == null) return false;
  return signedIn.difference(created).abs() < const Duration(seconds: 10);
}

/// Adres değişikliği hâlâ onay bekliyor mu?
///
/// GoTrue `new_email` alanını değişiklik TAM onaylandığında temizler. Çift
/// onay açıkken ilk kod doğrulandıktan sonra bu alan dolu kalır; "başarılı"
/// deyip ekranı kapatmak kullanıcıyı adresi değişmemiş hâlde bırakır.
bool isEmailChangePending(User? user) {
  final pending = user?.newEmail;
  return pending != null && pending.isNotEmpty;
}

/// `updateUser(email:)` sonrası bağlama BİTMİŞ Mİ?
///
/// Sunucuda e-posta onayı kapalıysa (GoTrue `MAILER_AUTOCONFIRM`) adres anında
/// bağlanır: kullanıcı artık anonim değildir, `email` hedefe eşittir ve bekleyen
/// bir değişiklik (`newEmail`) yoktur. Bu durumda kod ne üretilir ne gönderilir
/// — arayüzün kod ekranı açması kullanıcıyı hiç gelmeyecek bir e-postayı
/// beklemeye mahkûm eder.
///
/// Onay AÇIKKEN (Falcım'ın doğru yapılandırması) sunucu `newEmail` doldurur ve
/// kullanıcıyı anonim BIRAKIR → false döner, kod adımına geçilir.
bool isEmailLinkSettled(User? user, String targetEmail) {
  if (user == null || user.isAnonymous) return false;
  final pending = user.newEmail;
  if (pending != null && pending.isNotEmpty) return false;
  final current = user.email;
  if (current == null || current.isEmpty) return false;
  return current.toLowerCase() == targetEmail.trim().toLowerCase();
}

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(ref.watch(supabaseProvider)),
);

/// Anonim kullanıcının kalıcı kimliğe yükseltilmesi ve mevcut hesaba giriş.
///
/// **Yükseltme (link) ile giriş (signIn) aynı şey DEĞİLDİR:**
/// - [linkProvider] / [verifyLinkEmailCode] mevcut oturumun `uid`'sini KORUR.
///   Krediler, fal geçmişi ve RevenueCat `appUserID` eşlemesi yerinde kalır.
///   Anonim kullanıcının hesabını "kaydetmesi" budur.
/// - [signInWithProvider] / [verifySignInEmailCode] BAŞKA bir kullanıcıya
///   geçer; `uid` DEĞİŞİR. Yeni cihazda mevcut hesaba dönmek içindir. Çağıran,
///   geçişten önce mevcut anonim hesapta değer kalıp kalmadığını sormalı
///   (bkz. [anonAccountValueProvider]) ve sonrasında uygulamayı yeniden
///   önyüklemelidir (RevenueCat kullanıcısı dahil).
class AuthService {
  AuthService(this._client);

  final SupabaseClient _client;

  bool _googleReady = false;
  String? _suggestedFullName;

  User? get currentUser => _client.auth.currentUser;

  /// Apple'ın ilk yetkilendirmede verdiği ad — SONRAKİ girişlerde bir daha
  /// dönmez. Onboarding ad alanını ön doldurmak için saklanır; başka yerde
  /// kullanılmadığı için sunucuya hiç gitmez.
  String? get suggestedFullName => _suggestedFullName;

  /// Oturum anonim mi — yani hesap henüz korunmamış mı?
  bool get isAnonymous => currentUser?.isAnonymous ?? true;

  /// Hesaba bağlı e-posta (varsa) — profil ekranında gösterilir.
  String? get linkedEmail {
    final email = currentUser?.email;
    return (email != null && email.isNotEmpty) ? email : null;
  }

  /// Bağlı sağlayıcılar (`apple`, `google`, `email`).
  Set<String> get linkedProviders =>
      currentUser?.identities?.map((i) => i.provider).toSet() ?? const {};

  // ------------------------------------------------------------ sağlayıcılar

  /// Apple/Google kimliğini MEVCUT kullanıcıya bağlar — `uid` değişmez.
  Future<AuthOutcome> linkProvider(AuthMethod method) =>
      _runProvider(method, link: true);

  /// Apple/Google kimliğiyle mevcut hesaba GİRER — `uid` değişir.
  Future<AuthOutcome> signInWithProvider(AuthMethod method) =>
      _runProvider(method, link: false);

  Future<AuthOutcome> _runProvider(
    AuthMethod method, {
    required bool link,
  }) async {
    assert(
      method != AuthMethod.email,
      'E-posta için ayrı kod akışı kullanılır',
    );
    try {
      // Bağlama mevcut oturum üzerinde çalışır; çıkış yapmış kullanıcıda
      // oturum yoktur ve `linkIdentityWithIdToken` 401 döner.
      if (link) await _ensureSession();

      final token = switch (method) {
        AuthMethod.apple => await _appleToken(),
        AuthMethod.google => await _googleToken(),
        AuthMethod.email => null,
      };
      // null = kullanıcı vazgeçti
      if (token == null) return AuthOutcome.cancelled;

      final provider = method == AuthMethod.apple
          ? OAuthProvider.apple
          : OAuthProvider.google;

      if (link) {
        await _client.auth.linkIdentityWithIdToken(
          provider: provider,
          idToken: token.idToken,
          accessToken: token.accessToken,
          nonce: token.nonce,
        );
        // Yerel kullanıcı nesnesindeki kimlik listesi kendiliğinden
        // tazelenmez; profil ve yönetim ekranı eski listeyi gösterirdi.
        await _refreshUserQuietly();
        return AuthOutcome.success;
      }

      // Girişte kimlik kayıtlı değilse sunucu YENİ hesap açar; geri dönebilmek
      // için mevcut oturumun yenileme jetonu önceden alınır.
      final previousRefreshToken = _client.auth.currentSession?.refreshToken;
      await _client.auth.signInWithIdToken(
        provider: provider,
        idToken: token.idToken,
        accessToken: token.accessToken,
        nonce: token.nonce,
      );
      return await _undoAccidentalSignUp(previousRefreshToken);
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } on SignInWithAppleAuthorizationException catch (e) {
      return e.code == AuthorizationErrorCode.canceled
          ? AuthOutcome.cancelled
          : AuthOutcome.error;
    } on GoogleSignInException catch (e) {
      return e.code == GoogleSignInExceptionCode.canceled
          ? AuthOutcome.cancelled
          : AuthOutcome.error;
    } catch (e) {
      debugPrint('kimlik işlemi hatası: $e');
      return AuthOutcome.error;
    }
  }

  /// Sağlayıcı girişi yeni bir hesap AÇTIYSA onu geri alır.
  ///
  /// Kullanıcı "zaten hesabım var" dedi; kimlik kayıtlı değilse ona hesabı
  /// olmadığını söylemek gerekir — boş bir hesaba yerleştirip "hoş geldin"
  /// demek hem yanlış hem de cihazdaki anonim hesabı kurban eder.
  ///
  /// Sıra önemlidir: ÖNCE eski oturuma dönülür (kritik yol), silme sonra ve
  /// en iyi çaba olarak yapılır. Tersi sırada silme başarılı olup geri dönüş
  /// başarısız olsaydı kullanıcı oturumsuz kalırdı.
  Future<AuthOutcome> _undoAccidentalSignUp(
    String? previousRefreshToken,
  ) async {
    final session = _client.auth.currentSession;
    final user = session?.user;
    if (user == null) return AuthOutcome.success;
    // Dönülecek oturum yoksa iptal etmek kullanıcıyı oturumsuz bırakır.
    if (previousRefreshToken == null) return AuthOutcome.success;
    if (!isFreshlySignedUpUser(user)) return AuthOutcome.success;
    // İkinci kapı: gerçek bir hesabı ASLA silmemek için profil de boş olmalı.
    // Yeni kullanıcıya `handle_new_user` tetikleyicisi satır açar, o yüzden
    // ölçüt satırın varlığı değil, onboarding'in tamamlanmış olmasıdır.
    if (!await _hasCompletedOnboarding(user.id)) {
      final orphanToken = session!.accessToken;
      try {
        await _client.auth.setSession(previousRefreshToken);
      } catch (e) {
        debugPrint('önceki oturuma dönülemedi: $e');
        return AuthOutcome.error;
      }
      try {
        // Jeton açıkça geçilir: istemci artık eski kullanıcının oturumunda.
        await _client.functions.invoke(
          'delete-account',
          headers: {'Authorization': 'Bearer $orphanToken'},
        );
      } catch (e) {
        // Silinemezse yalnızca boş bir kayıt kalır — kullanıcı etkilenmez.
        debugPrint('kazara açılan hesap silinemedi: $e');
      }
      return AuthOutcome.noAccount;
    }
    return AuthOutcome.success;
  }

  /// Hesap gerçekten kullanılmış mı? Okunamıyorsa **true** döner: şüphede
  /// hesabı "boş" saymak silmeye yol açardı.
  Future<bool> _hasCompletedOnboarding(String userId) async {
    try {
      final row = await _client
          .from('profiles')
          .select('display_name')
          .eq('id', userId)
          .maybeSingle();
      final name = row?['display_name'] as String?;
      return name != null && name.trim().isNotEmpty;
    } catch (e) {
      debugPrint('profil kontrolü başarısız: $e');
      return true;
    }
  }

  /// Bağlı bir giriş yöntemini hesaptan çıkarır.
  ///
  /// Son kimlik ASLA çıkarılamaz — kullanıcı kendi hesabına giremez hâle
  /// gelirdi. Arayüz düğmeyi zaten gizler; buradaki denetim, listenin bayat
  /// olduğu yarışları da kapatır (son söz yine sunucunundur).
  Future<AuthOutcome> unlinkProvider(String provider) async {
    try {
      final identities = currentUser?.identities ?? const <UserIdentity>[];
      if (identities.length < 2) return AuthOutcome.lastIdentity;

      UserIdentity? target;
      for (final identity in identities) {
        if (identity.provider == provider) {
          target = identity;
          break;
        }
      }
      if (target == null) return AuthOutcome.error;

      await _client.auth.unlinkIdentity(target);
      await _refreshUserQuietly();
      return AuthOutcome.success;
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('kimlik çıkarma hatası: $e');
      return AuthOutcome.error;
    }
  }

  /// Oturumu tazeleyip `currentUser`'ı günceller. Sessizdir: tazeleme
  /// başarısız olsa da asıl işlem başarılıdır, kullanıcıya hata göstermek
  /// yanıltıcı olurdu.
  Future<void> _refreshUserQuietly() async {
    try {
      await _client.auth.refreshSession();
    } catch (e) {
      debugPrint('oturum tazelenemedi: $e');
    }
  }

  /// Bağlama yolları oturum ister. Çıkış yapmış kullanıcı giriş ekranında
  /// "yeni hesap koruyacağım"a geçtiğinde oturum yoktur; anonim oturum
  /// açılmazsa bağlama 401 ile düşer.
  Future<void> _ensureSession() async {
    if (_client.auth.currentSession != null) return;
    await _client.auth.signInAnonymously();
  }

  /// Apple kimlik jetonu. Nonce çift kullanılır: Apple'a SHA-256 ÖZETİ,
  /// Supabase'e HAM hâli gider — sunucu özeti yeniden hesaplayıp jetonun bu
  /// isteğe ait olduğunu doğrular (replay koruması).
  Future<_ProviderToken?> _appleToken() async {
    final rawNonce = generateNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final credential = await SignInWithApple.getAppleIDCredential(
      scopes: const [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
      nonce: hashedNonce,
      webAuthenticationOptions: _appleWebOptions(),
    );

    final idToken = credential.identityToken;
    if (idToken == null) return null;

    // Apple adı YALNIZCA ilk yetkilendirmede döner — kaçırılırsa bir daha
    // istenemez. `fullName` kapsamını isteyip kullanmamak, kullanıcıdan boşuna
    // veri istemek olurdu.
    final fullName = [credential.givenName, credential.familyName]
        .whereType<String>()
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(' ');
    if (fullName.isNotEmpty) _suggestedFullName = fullName;

    return _ProviderToken(idToken: idToken, nonce: rawNonce);
  }

  /// iOS dışında Apple, kendi web akışını kullanır (Services ID + dönüş adresi).
  WebAuthenticationOptions? _appleWebOptions() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) return null;
    if (AuthConfig.appleServiceId.isEmpty ||
        AuthConfig.appleRedirectUri.isEmpty) {
      return null;
    }
    return WebAuthenticationOptions(
      clientId: AuthConfig.appleServiceId,
      redirectUri: Uri.parse(AuthConfig.appleRedirectUri),
    );
  }

  Future<_ProviderToken?> _googleToken() async {
    final google = GoogleSignIn.instance;
    if (!_googleReady) {
      await google.initialize(
        clientId: AuthConfig.googleClientId,
        // Supabase id_token'ın `aud` alanını WEB istemci kimliğine göre
        // doğrular; bu alan boşsa giriş sunucuda reddedilir.
        serverClientId: AuthConfig.googleWebClientId,
      );
      _googleReady = true;
    }
    if (!google.supportsAuthenticate()) return null;

    // scopeHint: destekleyen platformlarda kimlik + yetki tek diyalogda alınır,
    // böylece aşağıdaki sessiz sorgu ikinci bir ekran açmadan yanıt verir.
    const scopes = ['email', 'profile'];
    final account = await google.authenticate(scopeHint: scopes);
    final idToken = account.authentication.idToken;
    if (idToken == null) return null;

    // access_token yalnızca id_token `at_hash` taşıyorsa gerekir. Önce sessiz
    // yol denenir; yoksa açık yetkilendirme istenir. Başarısız olursa jetonsuz
    // devam edilir — at_hash yoksa Supabase zaten istemez.
    String? accessToken;
    try {
      final authorization =
          await account.authorizationClient.authorizationForScopes(scopes) ??
          await account.authorizationClient.authorizeScopes(scopes);
      accessToken = authorization.accessToken;
    } catch (e) {
      debugPrint('Google yetkilendirme atlandı: $e');
    }

    return _ProviderToken(idToken: idToken, accessToken: accessToken);
  }

  // ----------------------------------------------------------------- e-posta

  /// Mevcut (anonim) hesaba e-posta bağlamak için doğrulama kodu gönderir.
  /// `uid` korunur. Supabase e-posta şablonunda `{{ .Token }}` bulunmalıdır;
  /// yalnız `{{ .ConfirmationURL }}` varsa kullanıcıya kod ULAŞMAZ.
  Future<AuthOutcome> sendLinkEmailCode(String email) async {
    final target = email.trim();
    try {
      await _ensureSession();
      final res = await _client.auth.updateUser(UserAttributes(email: target));
      return isEmailLinkSettled(res.user, target)
          ? AuthOutcome.completedWithoutCode
          : AuthOutcome.success;
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('e-posta bağlama kodu hatası: $e');
      return AuthOutcome.error;
    }
  }

  /// Bağlama kodunu doğrular — `uid` korunur, hesap kalıcı olur.
  ///
  /// MEVCUT bir adresi değiştirmek, sunucuda `double_confirm_changes` açıkken
  /// İKİ kod ister: biri yeni, biri eski adrese gider. İlk kod doğrulandığında
  /// değişiklik hâlâ beklemededir — arayüz ikincisini istemezse kullanıcı
  /// "tamamdır" sanır ve adres eski hâlinde kalır.
  Future<AuthOutcome> verifyLinkEmailCode({
    required String email,
    required String code,
  }) async {
    final outcome = await _verifyEmail(
      email: email,
      code: code,
      type: OtpType.emailChange,
    );
    if (outcome != AuthOutcome.success) return outcome;
    return isEmailChangePending(currentUser)
        ? AuthOutcome.needsSecondCode
        : AuthOutcome.success;
  }

  /// Mevcut bir hesaba girmek için kod gönderir. `shouldCreateUser: false` —
  /// kayıtlı olmayan adres yeni hesap AÇMAZ; kullanıcı yanlış adres girdiğinde
  /// sessizce boş bir hesaba düşmek yerine net hata alır.
  Future<AuthOutcome> sendSignInEmailCode(String email) async {
    try {
      await _client.auth.signInWithOtp(
        email: email.trim(),
        shouldCreateUser: false,
      );
      return AuthOutcome.success;
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('e-posta giriş kodu hatası: $e');
      return AuthOutcome.error;
    }
  }

  /// Giriş kodunu doğrular — `uid` DEĞİŞİR, çağıran yeniden önyüklemeli.
  Future<AuthOutcome> verifySignInEmailCode({
    required String email,
    required String code,
  }) => _verifyEmail(email: email, code: code, type: OtpType.email);

  Future<AuthOutcome> _verifyEmail({
    required String email,
    required String code,
    required OtpType type,
  }) async {
    try {
      await _client.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: type,
      );
      return AuthOutcome.success;
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('kod doğrulama hatası: $e');
      return AuthOutcome.error;
    }
  }

  AuthOutcome _mapAuthException(AuthException e) {
    debugPrint('AuthException(${e.code}): ${e.message}');
    return authOutcomeFor(code: e.code, statusCode: e.statusCode);
  }

  /// Sağlayıcı oturumunu yerelde kapatır. Supabase oturumu kapanırken
  /// çağrılır; yoksa Google bir sonraki girişte hesap seçtirmeden aynı hesaba
  /// döner ve kullanıcı hesap değiştiremez.
  Future<void> forgetProviderSessions() async {
    if (!AuthConfig.googleEnabled || !_googleReady) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Google signOut atlandı: $e');
    }
  }
}

class _ProviderToken {
  const _ProviderToken({required this.idToken, this.accessToken, this.nonce});

  final String idToken;
  final String? accessToken;
  final String? nonce;
}

/// Mevcut anonim hesapta kaybedilecek değer: harcanmamış kredi + fal sayısı.
///
/// Yeni cihazda "zaten hesabım var" akışına girmeden ÖNCE sorulur — başka bir
/// hesaba geçmek bu cihazdaki anonim hesabı ulaşılamaz kılar.
final anonAccountValueProvider = FutureProvider.autoDispose<AnonAccountValue>((
  ref,
) async {
  final client = ref.watch(supabaseProvider);
  final user = client.auth.currentUser;
  if (user == null || !user.isAnonymous) return const AnonAccountValue.empty();

  final profile = await client
      .from('profiles')
      .select('credits, bonus_free_fal')
      .eq('id', user.id)
      .maybeSingle();
  final fortunes = await client
      .from('fortunes')
      .count(CountOption.exact)
      .eq('user_id', user.id);

  return AnonAccountValue(
    credits: (profile?['credits'] as num?)?.toInt() ?? 0,
    bonusFreeFal: (profile?['bonus_free_fal'] as num?)?.toInt() ?? 0,
    fortunes: fortunes,
  );
});

class AnonAccountValue {
  const AnonAccountValue({
    required this.credits,
    required this.bonusFreeFal,
    required this.fortunes,
  });

  const AnonAccountValue.empty() : credits = 0, bonusFreeFal = 0, fortunes = 0;

  final int credits;
  final int bonusFreeFal;
  final int fortunes;

  /// Hoş geldin kredisi tek başına uyarı vermeye değmez; kullanıcı henüz
  /// hiçbir şey yapmamışken korkutucu bir diyalog göstermek dönüşümü kırar.
  bool get isWorthWarning => credits > 1 || fortunes > 0 || bonusFreeFal > 0;
}
