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

/// Kimlik işlemlerinin sonucu.
///
/// [success] ile [switched] ayrımı arayüz için kritiktir: ilkinde `uid`
/// korunur (ekran kapanır, kullanıcı kaldığı yerden devam eder), ikincisinde
/// DEĞİŞİR (profil, krediler ve RevenueCat kullanıcısı yeniden kurulmalı).
enum AuthOutcome {
  /// İşlem tamamlandı ve oturum sahibi DEĞİŞMEDİ — `uid` korundu.
  ///
  /// Sunucuda e-posta onayı kapalıysa (GoTrue `MAILER_AUTOCONFIRM`) e-posta
  /// yolu da buraya düşer: adres anında bağlanır, kod ne üretilir ne
  /// gönderilir. Kod ekranını açmak kullanıcıyı asla gelmeyecek bir e-postayı
  /// beklemeye mahkûm ederdi.
  success,

  /// Kimlik BAŞKA bir hesaba aitti ve o hesaba GİRİLDİ — `uid` değişti.
  /// Çağıran uygulamayı yeniden önyüklemelidir.
  switched,

  /// Doğrulama kodu yola çıktı; kod adımı açılmalı.
  codeSent,

  /// Kullanıcı sağlayıcı ekranını kapattı ya da hesap değiştirmekten vazgeçti
  /// — hata değil, sessizce geç.
  cancelled,

  /// Kimlik (Apple/Google hesabı ya da e-posta) BAŞKA bir kullanıcıya bağlı.
  ///
  /// Yalnız AÇIK bağlama akışında (yönetim ekranı) bir hatadır. Tek yollu
  /// [AuthService.continueWithProvider] / [AuthService.continueWithEmail]
  /// bunu kendi içinde girişe çevirir; arayüze hiç ulaşmaz.
  identityTaken,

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
///
/// "Kayıtlı hesap yok" (`user_not_found`, `otp_disabled`, `signup_disabled`)
/// için ayrı bir sonuç YOKTUR: giriş çağrıları artık yalnızca sunucu kimliğin
/// kayıtlı olduğunu söyledikten SONRA yapılıyor, o yüzden bu kodlar ancak
/// yapılandırma hatasında ya da yarışta görülür — ikisi de genel hata.
AuthOutcome authOutcomeFor({String? code, String? statusCode}) {
  return switch (code) {
    'identity_already_exists' || 'email_exists' => AuthOutcome.identityTaken,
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
/// **Kayıt ile giriş teknik olarak farklıdır ama kullanıcıya SORULMAZ.**
/// Bir kimliğin kayıtlı olup olmadığını yalnızca sunucu bilir; kullanıcıyı
/// kendini "yeni" ya da "geri dönen" diye sınıflandırmaya zorlamak, yanlış
/// dalı seçtiğinde onu çıkmaza sokar. [continueWithProvider] ve
/// [continueWithEmail] bu yüzden TEK yoldur: önce bağlamayı dener, kimlik
/// başkasına aitse aynı jetonla o hesaba girer.
/// - Bağlama başarılıysa `uid` KORUNUR ([AuthOutcome.success]): krediler,
///   fal geçmişi ve RevenueCat `appUserID` eşlemesi yerinde kalır.
/// - Giriş yapıldıysa `uid` DEĞİŞİR ([AuthOutcome.switched]): çağıran
///   uygulamayı yeniden önyüklemelidir (RevenueCat kullanıcısı dahil).
///
/// [linkProvider] / [linkEmail] ise AÇIK bağlamadır — kullanıcı zaten kendi
/// hesabındayken ikinci bir yöntem eklerken kullanılır ve asla hesap
/// değiştirmez.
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

  /// **Tek yol.** Apple/Google kimliğini önce mevcut (anonim) hesaba bağlamayı
  /// dener; kimlik başka bir hesaba aitse AYNI jetonla o hesaba girer.
  ///
  /// Kullanıcıya "kaydoluyor musun, giriyor musun" diye sorulmaz — sorunun
  /// yanıtını yalnızca sunucu bilir. Sağlayıcı ekranı da tek kez açılır:
  /// bağlama reddedildiğinde jeton hâlâ geçerlidir, ikinci bir Apple/Google
  /// diyaloğu göstermek kullanıcıya aynı işi iki kez yaptırmak olurdu.
  ///
  /// [confirmSwitch] YALNIZCA hesap değiştirileceği kesinleştiğinde çağrılır:
  /// bu cihazdaki anonim hesap ulaşılamaz hâle geleceği için kaybedilecek
  /// değer varsa kullanıcı onaylamalıdır (bkz. [anonAccountValueProvider]).
  /// Bağlama başarılı olduğunda kaybedilen bir şey yoktur, uyarı da çıkmaz.
  Future<AuthOutcome> continueWithProvider(
    AuthMethod method, {
    required Future<bool> Function() confirmSwitch,
  }) {
    return _withProviderToken(method, (provider, token) async {
      try {
        await _linkToken(provider, token);
        return AuthOutcome.success;
      } on AuthException catch (e) {
        // Saf eşleyici: günlüğe yazan `_mapAuthException` dıştaki yakalayıcıda
        // zaten çalışacak, burada çağırmak aynı hatayı iki kez basardı.
        if (authOutcomeFor(code: e.code, statusCode: e.statusCode) !=
            AuthOutcome.identityTaken) {
          rethrow;
        }
      }
      // Sunucu "bu kimlik başkasına ait" dedi: kimliğin kayıtlı olduğu KESİN,
      // dolayısıyla aşağıdaki giriş yeni hesap açamaz.
      if (!await confirmSwitch()) return AuthOutcome.cancelled;
      return _signInWithToken(provider, token);
    });
  }

  /// Apple/Google kimliğini MEVCUT kullanıcıya bağlar — `uid` asla değişmez.
  /// Yönetim ekranı için: kullanıcı kendi hesabına ikinci bir yöntem ekler,
  /// kimlik başkasına aitse bu bir HATADIR ([AuthOutcome.identityTaken]).
  Future<AuthOutcome> linkProvider(AuthMethod method) {
    return _withProviderToken(method, (provider, token) async {
      await _linkToken(provider, token);
      return AuthOutcome.success;
    });
  }

  /// Sağlayıcı jetonunu alır ve [action]'ı ortak hata eşlemesiyle çalıştırır.
  Future<AuthOutcome> _withProviderToken(
    AuthMethod method,
    Future<AuthOutcome> Function(OAuthProvider provider, _ProviderToken token)
    action,
  ) async {
    assert(
      method != AuthMethod.email,
      'E-posta için ayrı kod akışı kullanılır',
    );
    try {
      // Bağlama mevcut oturum üzerinde çalışır; çıkış yapmış kullanıcıda
      // oturum yoktur ve `linkIdentityWithIdToken` 401 döner.
      await _ensureSession();

      final token = switch (method) {
        AuthMethod.apple => await _appleToken(),
        AuthMethod.google => await _googleToken(),
        AuthMethod.email => null,
      };
      // null = kullanıcı vazgeçti
      if (token == null) return AuthOutcome.cancelled;

      return await action(
        method == AuthMethod.apple ? OAuthProvider.apple : OAuthProvider.google,
        token,
      );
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

  Future<void> _linkToken(OAuthProvider provider, _ProviderToken token) async {
    await _client.auth.linkIdentityWithIdToken(
      provider: provider,
      idToken: token.idToken,
      accessToken: token.accessToken,
      nonce: token.nonce,
    );
    // Yerel kullanıcı nesnesindeki kimlik listesi kendiliğinden tazelenmez;
    // profil ve yönetim ekranı eski listeyi gösterirdi.
    await _refreshUserQuietly();
  }

  /// Kayıtlı olduğu DOĞRULANMIŞ bir kimlikle giriş yapar.
  ///
  /// Hesabın gerçekten değişip değişmediği `uid` karşılaştırmasıyla ölçülür:
  /// kimlik zaten bu kullanıcıya bağlıysa (yarış, çift dokunuş) giriş sessizce
  /// aynı hesaba düşer ve uygulamayı boşuna yeniden önyüklememek gerekir.
  Future<AuthOutcome> _signInWithToken(
    OAuthProvider provider,
    _ProviderToken token,
  ) async {
    final previousUid = currentUser?.id;
    await _client.auth.signInWithIdToken(
      provider: provider,
      idToken: token.idToken,
      accessToken: token.accessToken,
      nonce: token.nonce,
    );
    return currentUser?.id == previousUid
        ? AuthOutcome.success
        : AuthOutcome.switched;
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

  /// **Tek yol (e-posta).** Adresi önce mevcut hesaba bağlamayı dener; adres
  /// başka bir hesaba aitse o hesaba giriş kodu gönderir.
  ///
  /// Kullanıcı iki durumun farkını görmez: aynı adresi bir kez yazar, aynı
  /// ekranda aynı kodu girer. Hangi dalda olduğunu [verifyEmailCode] sunucu
  /// durumundan türetir.
  ///
  /// Supabase e-posta şablonunda `{{ .Token }}` bulunmalıdır; yalnız
  /// `{{ .ConfirmationURL }}` varsa kullanıcıya kod ULAŞMAZ.
  Future<AuthOutcome> continueWithEmail(
    String email, {
    required Future<bool> Function() confirmSwitch,
  }) async {
    final target = email.trim();
    try {
      await _ensureSession();
      try {
        return await _linkEmail(target);
      } on AuthException catch (e) {
        if (authOutcomeFor(code: e.code, statusCode: e.statusCode) !=
            AuthOutcome.identityTaken) {
          rethrow;
        }
      }
      // Adres kayıtlı: `shouldCreateUser: false` ile giriş kodu istenir, yani
      // bu çağrı hiçbir koşulda yeni hesap açamaz.
      if (!await confirmSwitch()) return AuthOutcome.cancelled;
      await _client.auth.signInWithOtp(
        email: target,
        shouldCreateUser: false,
      );
      return AuthOutcome.codeSent;
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('e-posta akışı hatası: $e');
      return AuthOutcome.error;
    }
  }

  /// Adresi MEVCUT hesaba bağlar/değiştirir — `uid` asla değişmez. Yönetim
  /// ekranı için: adres başkasına aitse bu bir HATADIR, giriş önerilmez.
  Future<AuthOutcome> linkEmail(String email) async {
    try {
      await _ensureSession();
      return await _linkEmail(email.trim());
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('e-posta bağlama hatası: $e');
      return AuthOutcome.error;
    }
  }

  /// `AuthException`'ı YUTMAZ: çağıran "kimlik başkasına ait" dalını kendisi
  /// ele almalıdır (biri girişe çevirir, diğeri hata gösterir).
  Future<AuthOutcome> _linkEmail(String target) async {
    final res = await _client.auth.updateUser(UserAttributes(email: target));
    return isEmailLinkSettled(res.user, target)
        ? AuthOutcome.success
        : AuthOutcome.codeSent;
  }

  /// Kodu doğrular.
  ///
  /// Kodun BAĞLAMA mı GİRİŞ mi olduğunu sunucu durumundan türetir — arayüzün
  /// bunu hatırlamasına gerek yoktur. Bekleyen bir adres değişikliği varsa
  /// (`new_email` dolu) kod o değişikliğe aittir; yoksa giriş kodudur.
  ///
  /// MEVCUT bir adresi değiştirmek, sunucuda `double_confirm_changes` açıkken
  /// İKİ kod ister: biri yeni, biri ESKİ adrese gider. İlk kod doğrulandığında
  /// değişiklik hâlâ beklemededir — arayüz ikincisini istemezse kullanıcı
  /// "tamamdır" sanır ve adres eski hâlinde kalır.
  Future<AuthOutcome> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    final isChange = isEmailChangePending(currentUser);
    final previousUid = currentUser?.id;
    try {
      await _client.auth.verifyOTP(
        email: email.trim(),
        token: code.trim(),
        type: isChange ? OtpType.emailChange : OtpType.email,
      );
    } on AuthException catch (e) {
      return _mapAuthException(e);
    } catch (e) {
      debugPrint('kod doğrulama hatası: $e');
      return AuthOutcome.error;
    }
    if (isEmailChangePending(currentUser)) return AuthOutcome.needsSecondCode;
    return currentUser?.id == previousUid
        ? AuthOutcome.success
        : AuthOutcome.switched;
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
