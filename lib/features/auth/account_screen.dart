import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../core/auth_config.dart';
import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import 'auth_service.dart';

/// Kimlik listesinin görünüm sırası — sağlayıcı düğmeleriyle aynı sıra.
const _providerOrder = ['apple', 'google', 'email'];

String _providerName(AppLocalizations l10n, String provider) =>
    switch (provider) {
      'apple' => l10n.acctProviderApple,
      'google' => l10n.acctProviderGoogle,
      _ => l10n.acctProviderEmail,
    };

/// Ekranın iki BAĞLAMI vardır ve kullanıcı bunlar arasında seçim YAPMAZ:
/// hangisinin açılacağını çağıran ekran bilir.
///
/// - [connect]: hesabı kalıcı bir kimliğe bağlar. Kimlik zaten kayıtlıysa akış
///   kendiliğinden o hesaba GİRİŞE döner — "kaydolmak mı istiyorsun, giriş mi"
///   sorusu hiç sorulmaz, çünkü yanıtı yalnızca sunucu bilir.
/// - [manage]: korunmuş hesabın giriş yöntemlerini ekler/çıkarır. `uid` asla
///   değişmez; burada bir kimlik başkasına aitse bu bir hatadır.
enum AccountMode { connect, manage }

enum _Step { providers, email, code }

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key, this.mode = AccountMode.connect});

  final AccountMode mode;

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  // Hata sonrası odak hatalı alana geri döner (WCAG focus-management):
  // kullanıcı hatayı okuyup elini klavyeye atmak zorunda kalmasın.
  final _emailFocus = FocusNode();
  final _codeFocus = FocusNode();

  _Step _step = _Step.providers;
  String _sentTo = '';
  bool _busy = false;
  String? _error;

  /// Yeniden gönderme bekleme süresi (sn). Sunucunun kendi hız sınırı 60
  /// saniyedir; düğmeyi serbest bırakmak kullanıcıya kod yerine "çok fazla
  /// deneme" hatası kazandırır. Kalan süreyi göstermek beklemeyi ölçülebilir
  /// kılar — sessizce pasif bir düğme "bozuk" gibi görünür.
  static const _resendCooldown = 60;
  int _resendIn = 0;
  Timer? _resendTimer;

  /// Adres DEĞİŞTİRİLİYORSA hesabın o anki adresi. Çift onay açıkken ikinci
  /// kod buraya gider; kullanıcıya hangi posta kutusuna bakacağını söylemek
  /// için saklanır.
  String? _previousEmail;

  /// Kod adımı ikinci (eski adres) onayında mı?
  bool _secondCode = false;

  /// Hesap değiştirme uyarısı bu ziyarette onaylandı mı? Kodu yeniden
  /// göndermek aynı uyarıyı ikinci kez çıkarmamalı — kullanıcı kararını
  /// verdi, her denemede yeniden sormak onu kararsız bırakır.
  bool _switchConfirmed = false;

  bool get _isManage => widget.mode == AccountMode.manage;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _emailFocus.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendIn = _resendCooldown);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() => _resendIn--);
      if (_resendIn <= 0) timer.cancel();
    });
  }

  /// Hatayı gösterir ve odağı ilgili alana geri verir.
  void _fail(String message, FocusNode? focus) {
    setState(() => _error = message);
    focus?.requestFocus();
  }

  // ------------------------------------------------------------- akış kontrol

  /// Sağlayıcı/kod işlemlerini ortak meşguliyet + hata sarmalayıcısıyla çalıştırır.
  Future<void> _run(Future<AuthOutcome> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final outcome = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    _handle(outcome);
  }

  void _handle(AuthOutcome outcome) {
    final l10n = context.l10n;
    switch (outcome) {
      case AuthOutcome.success:
        _onDone(switched: false);
      case AuthOutcome.switched:
        _onDone(switched: true);
      case AuthOutcome.codeSent:
        // Kod adımına geçişi çağıran yapar: hedef adresi orası bilir.
        break;
      case AuthOutcome.cancelled:
        break; // kullanıcı vazgeçti — hata gösterme
      case AuthOutcome.identityTaken:
        // Tek yollu akışta buraya düşülmez (servis girişe çevirir); yalnızca
        // yönetim ekranında, "bu kimlik başkasının" anlamında görünür.
        setState(() => _error = l10n.acctErrIdentityTaken);
      case AuthOutcome.invalidCode:
        setState(() => _error = l10n.acctErrInvalidCode);
      case AuthOutcome.rateLimited:
        setState(() => _error = l10n.acctErrRateLimited);
      case AuthOutcome.lastIdentity:
        setState(() => _error = l10n.acctErrLastIdentity);
      case AuthOutcome.needsSecondCode:
        _askSecondCode();
      case AuthOutcome.linkingDisabled:
      case AuthOutcome.error:
        setState(() => _error = l10n.acctErrGeneric);
    }
  }

  /// [switched] = kimlik başka bir hesaba aitti ve o hesaba girildi: `uid`
  /// değişti, profil/kredi/RevenueCat kullanıcısı baştan kurulmalı.
  void _onDone({required bool switched}) {
    final l10n = context.l10n;
    // Kimlik doğrulandı: platformun parola yöneticisine "bu adresi kaydet"
    // diyebilmesi için otomatik doldurma bağlamı burada kapatılır.
    TextInput.finishAutofillContext();
    final message = switch ((switched, _isManage)) {
      (true, _) => l10n.acctSignInSuccess,
      (false, true) => l10n.acctManageSuccess,
      (false, false) => l10n.acctProtectSuccess,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));

    if (_isManage) {
      // Ekranı kapatmak, eklenen yöntemin listeye düştüğünü görmeyi engellerdi.
      // Listeye dön: `linkedIdentityProvider` tazelenmiş kullanıcıyı yayınlar.
      setState(() {
        _step = _Step.providers;
        _error = null;
        _codeController.clear();
      });
      return;
    }

    if (switched) {
      // uid DEĞİŞTİ: profil, krediler ve RevenueCat kullanıcısı yeniden
      // kurulmalı. Splash bunların hepsini sırayla yapar.
      context.go('/');
      return;
    }
    // uid değişmedi; profil akışı zaten canlı — geri dön.
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  /// İlk kod doğrulandı ama değişiklik hâlâ beklemede: ikinci kodu iste.
  ///
  /// Sunucuda `double_confirm_changes` açık — adres ancak ESKİ kutuya da
  /// erişim kanıtlanınca değişir. Burada "başarılı" deyip çıkmak, kullanıcıyı
  /// adresi değişmemiş hâlde bırakırdı.
  void _askSecondCode() {
    setState(() {
      _secondCode = true;
      _error = null;
      _codeController.clear();
      // Eski adres bilinmiyorsa hedefi olduğu gibi bırak: yanlış bir adres
      // göstermektense yalnızca "ikinci kod gerekiyor" demek daha dürüst.
      _sentTo = _previousEmail ?? _sentTo;
    });
    _codeFocus.requestFocus();
  }

  /// Başka bir hesaba geçmek bu cihazdaki anonim hesabı ULAŞILAMAZ kılar.
  /// Kaybedilecek bir şey varsa önce açıkça sor.
  ///
  /// Servis bunu YALNIZCA kimliğin başka bir hesaba ait olduğu kesinleştikten
  /// sonra çağırır: bağlama başarılı olduğunda kaybedilen bir şey yoktur ve
  /// kullanıcı boşuna korkutulmaz.
  Future<bool> _confirmSwitch() async {
    if (_switchConfirmed) return true;
    final l10n = context.l10n;
    final AnonAccountValue value;
    try {
      value = await ref.read(anonAccountValueProvider.future);
    } catch (_) {
      // Bakiye okunamadı (ör. çevrimdışı): kullanıcıyı bloklama, akış sürsün.
      return mounted;
    }
    if (!mounted) return false;
    if (!value.isWorthWarning) {
      _switchConfirmed = true;
      return true;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.acctSwitchWarnTitle),
        content: Text(l10n.acctSwitchWarnBody(value.credits, value.fortunes)),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: dangerDialogButtonStyle(),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.acctSwitchWarnConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) _switchConfirmed = true;
    return confirmed == true;
  }

  // ------------------------------------------------------------- eylemler

  Future<void> _useProvider(AuthMethod method) {
    final auth = ref.read(authServiceProvider);
    return _run(
      () => _isManage
          ? auth.linkProvider(method)
          : auth.continueWithProvider(method, confirmSwitch: _confirmSwitch),
    );
  }

  Future<void> _sendCode({required bool resend}) async {
    final email = _emailController.text.trim();
    if (!isValidEmail(email)) {
      _fail(context.l10n.acctErrEmailInvalid, _emailFocus);
      return;
    }
    final auth = ref.read(authServiceProvider);
    if (_busy) return;
    // Hesapta zaten bir adres varsa bu bir DEĞİŞİKLİKTİR ve ikinci onay kodu
    // buraya gider. Gönderim anındaki adresi yakala.
    _previousEmail = _isManage ? ref.read(linkedIdentityProvider).email : null;
    setState(() {
      _busy = true;
      _error = null;
    });
    final outcome = await (_isManage
        ? auth.linkEmail(email)
        : auth.continueWithEmail(email, confirmSwitch: _confirmSwitch));
    if (!mounted) return;
    setState(() => _busy = false);

    // Sunucu onayı kapalıysa bağlama zaten bitmiştir (`success`) — kod ekranı
    // AÇILMAZ, yoksa kullanıcı hiç gelmeyecek bir e-postayı bekler.
    if (outcome == AuthOutcome.codeSent) {
      setState(() {
        _sentTo = email;
        _secondCode = false;
        _codeController.clear();
      });
      if (!resend) _goTo(_Step.code);
      _startResendCooldown();
      return;
    }
    _handle(outcome);
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (code.length < 6) {
      _fail(context.l10n.acctErrInvalidCode, _codeFocus);
      return;
    }
    final auth = ref.read(authServiceProvider);
    await _run(() => auth.verifyEmailCode(email: _sentTo, code: code));
  }

  // --------------------------------------------------------------- gezinme

  /// Adımlar iç Navigator'ın GERÇEK rotalarıdır.
  ///
  /// Tek rota içinde `PopScope(canPop:false)` ile adım tutmak Android'de
  /// çalışıyordu ama iOS'ta kenar kaydırma hareketini tamamen ÖLDÜRÜYORDU:
  /// Flutter, canPop false iken Cupertino geri hareketini devre dışı bırakır
  /// ve geri çağrısını hiç tetiklemez. Adımlar rota olunca hareket yerel
  /// davranışını geri kazanır — bir adım geri alır, ekranı kapatmaz.
  final _steps = GlobalKey<NavigatorState>();

  /// İleri: sayfa listesine yeni adım eklenir.
  void _goTo(_Step step) => setState(() {
    _step = step;
    _error = null;
  });

  /// Geri: DAİMA iç Navigator üzerinden. Durum [_onStepRemoved] içinde
  /// güncellenir, böylece hareketle ve düğmeyle gelen geri aynı yolu izler.
  void _popStep() => _steps.currentState?.maybePop();

  void _onStepRemoved(Page<Object?> page) {
    final removed = (page.key as ValueKey<_Step>).value;
    // Sayfa listeden çıkarılarak (ör. yönetim modunda başarı) kaldırıldıysa
    // durum zaten güncel; ikinci kez geri almak adımı fazladan geriletirdi.
    if (_step != removed) return;
    setState(() {
      _step = removed == _Step.code ? _Step.email : _Step.providers;
      _error = null;
    });
  }

  /// İlk adımdaki geri: ekranı kapatır.
  void _closeScreen() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    // Çıkış sonrası bu ekrana `go` ile gelinir: geride yığın yoktur ve oturum
    // da olmayabilir. Splash her iki durumu da toparlar; '/home' oturumsuz
    // açılırsa boş profille karşılaşılır.
    context.go('/');
  }

  // --------------------------------------------------------------- arayüz

  @override
  Widget build(BuildContext context) {
    // Android sistem geri tuşu önce iç Navigator'a sorulur; alacak adım
    // kalmadığında dış rota normal şekilde kapanır.
    return NavigatorPopHandler(
      onPopWithResult: (_) => _popStep(),
      child: Navigator(
        key: _steps,
        onDidRemovePage: _onStepRemoved,
        pages: [
          MaterialPage(
            key: const ValueKey(_Step.providers),
            child: buildStep(_Step.providers),
          ),
          if (_step != _Step.providers)
            MaterialPage(
              key: const ValueKey(_Step.email),
              child: buildStep(_Step.email),
            ),
          if (_step == _Step.code)
            MaterialPage(
              key: const ValueKey(_Step.code),
              child: buildStep(_Step.code),
            ),
        ],
      ),
    );
  }

  /// Tek adımın tam ekran görünümü.
  ///
  /// Başlık bloğu YALNIZCA ilk adımda durur; üç sayfada üst üste tekrarlamak
  /// itici olurdu. Sonraki adımlarda bağlamı AppBar başlığı taşır — o yüzden
  /// başlık moda değil ADIMA göre değişir, kullanıcı nerede olduğunu bilir.
  Widget buildStep(_Step step) {
    final l10n = context.l10n;
    final first = step == _Step.providers;
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (step) {
          _Step.providers when _isManage => l10n.acctManageTitle,
          _Step.providers => l10n.acctTitle,
          _Step.email => l10n.acctContinueEmail,
          _Step.code => l10n.acctCodeTitle,
        }),
        // İlk adımda geri = ekranı kapat; sonrakilerde varsayılan davranış
        // zaten iç Navigator'ı bir adım geri alır.
        leading: first
            ? BackButton(onPressed: _closeScreen)
            : const BackButton(),
      ),
      body: SafeArea(
        // Otomatik doldurma servisleri alanları bir GRUP olarak görmezse
        // Android'de kaydetme istemi hiç çıkmaz.
        child: AutofillGroup(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              if (first) ...[
                Icon(
                  _isManage
                      ? Icons.manage_accounts_outlined
                      : Icons.lock_outline,
                  size: 44,
                  color: FalcimColors.gold,
                ),
                const SizedBox(height: 16),
                Text(
                  _isManage
                      ? l10n.acctManageHeadline
                      : l10n.acctConnectHeadline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  _isManage ? l10n.acctManageBody : l10n.acctConnectBody,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: FalcimColors.textDim),
                ),
                const SizedBox(height: 28),
              ],
              ...switch (step) {
                _Step.providers when _isManage => _manageStep(l10n),
                _Step.providers => _connectStep(l10n),
                _Step.email => _emailStep(l10n),
                _Step.code => _codeStep(l10n),
              },
            ],
          ),
        ),
      ),
    );
  }

  /// Hata metni — HER ZAMAN sorunun çıktığı denetimin hemen altında durur
  /// (form altına toplanan hata mesajı kullanıcıyı arattırır). `liveRegion`
  /// olmadan ekran okuyucu hatanın belirdiğini hiç duyurmaz.
  Widget _errorText() {
    if (_error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          _error!,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: FalcimColors.danger),
        ),
      ),
    );
  }

  /// Apple düğmesi.
  ///
  /// SignInWithAppleButton null onPressed kabul etmez; meşgulken sadece geri
  /// dönmek düğmeyi "basılabilir ama hiçbir şey yapmıyor" hâline sokardı.
  /// Solgunlaştırıp dokunmayı tamamen kesiyoruz.
  ///
  /// IgnorePointer semantik ağacı DEĞİŞTİRMEZ: düğmeyi ekran okuyucuya etkin
  /// göstermeye devam ederdi. Düğümü kendimiz kurup içeridekini dışarıda
  /// bırakıyoruz ki durum doğru duyurulsun.
  ///
  /// **Yazı boyutu:** paket bütün ölçüleri `height`ten türetir
  /// (`fontSize = height * 0.43`) ama etiketi çizerken ortamdaki `textScaler`
  /// AYRICA uygulanır. Sabit yükseklikte, en büyük erişilebilirlik boyutunda
  /// etiket kutuyu taşıyıp KIRPILIYORDU. Ölçek burada sabitlenip yükseklik
  /// aynı katsayıyla büyütülüyor; oran korunuyor.
  ///
  /// Üst sınır var çünkü Apple düğmesi tek satırlıktır: sınırsız büyümede
  /// "Apple ile devam et" yataya sığmaz. Sınıra kadar sistem tercihine uyulur.
  Widget _appleButton(AppLocalizations l10n) {
    const baseHeight = 54.0;
    final scale = MediaQuery.textScalerOf(
      context,
    ).scale(1).clamp(1.0, 1.15).toDouble();
    return Semantics(
      button: true,
      enabled: !_busy,
      label: l10n.acctContinueApple,
      child: ExcludeSemantics(
        child: IgnorePointer(
          ignoring: _busy,
          child: Opacity(
            opacity: _busy ? 0.4 : 1,
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: scale,
              maxScaleFactor: scale,
              child: SignInWithAppleButton(
                text: l10n.acctContinueApple,
                height: baseHeight * scale,
                style: SignInWithAppleButtonStyle.white,
                borderRadius: const BorderRadius.all(Radius.circular(16)),
                onPressed: () => _useProvider(AuthMethod.apple),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _googleButton(AppLocalizations l10n) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : () => _useProvider(AuthMethod.google),
      icon: const _GoogleGlyph(),
      label: Text(l10n.acctContinueGoogle),
      style: OutlinedButton.styleFrom(
        foregroundColor: FalcimColors.text,
        side: const BorderSide(color: FalcimColors.surfaceHigh),
      ),
    );
  }

  Widget _emailButton(String label) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : () => _goTo(_Step.email),
      icon: const Icon(Icons.alternate_email, size: 20),
      label: Text(label),
    );
  }

  /// Hesabı kimliğe bağlama adımı — TEK karar: hangi yöntem.
  ///
  /// "Zaten hesabım var / yeni hesap açacağım" çatalı burada BİLEREK yok.
  /// Kimliğin kayıtlı olup olmadığını kullanıcı bilemez; yanlış dalı seçmesi
  /// onu ya boş bir hesaba ya da "hesap bulunamadı" hatasına düşürüyordu.
  /// Artık iki durumu da aynı düğme çözüyor (bkz. [AuthService.continueWithProvider]).
  List<Widget> _connectStep(AppLocalizations l10n) {
    return [
      // App Store 4.8: Google sunuluyorsa Apple da EŞ DEĞER görünürlükte
      // sunulmak zorunda — bu yüzden ilk sırada ve aynı boyutta.
      if (AuthConfig.appleEnabled) ...[
        _appleButton(l10n),
        const SizedBox(height: 12),
      ],
      if (AuthConfig.googleEnabled) ...[
        _googleButton(l10n),
        const SizedBox(height: 12),
      ],
      _emailButton(l10n.acctContinueEmail),
      _errorText(),
      const SizedBox(height: 20),
      // Gösterge dipnotun YERİNE geçmez, ÜSTÜNE gelir: yer değiştirseydi
      // sağlayıcı ekranı açılıp kapanırken metin zıplardı.
      if (_busy) ...[
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 20),
      ],
      Text(
        l10n.acctNoPassword,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ];
  }

  /// Korunmuş hesabın giriş yöntemleri: bağlı olanlar + eklenebilecekler.
  ///
  /// "Çıkar" düğmesi TEK yöntem kaldığında hiç GÖRÜNMEZ. Kullanıcıya kendini
  /// hesabının dışında bırakacak bir düğme sunup sonra hata göstermektense,
  /// nedenini baştan yazmak doğrusu.
  List<Widget> _manageStep(AppLocalizations l10n) {
    final identity = ref.watch(linkedIdentityProvider);
    final linked = identity.providers;
    final canUnlink = linked.length > 1;
    final hasEmail = linked.contains('email');

    Widget tile(String provider) {
      final label = _providerName(l10n, provider);
      // Apple "e-postamı gizle" ile bağlandığında adres olmayabilir; satır
      // yine de hangi yöntemin bağlı olduğunu söylemek zorunda.
      final notes = <String>[
        if (provider == 'email' && identity.email != null) identity.email!,
        if (!canUnlink) l10n.acctManageOnlyMethod,
      ];
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: provider == 'google'
            ? const _GoogleGlyph()
            : Icon(
                provider == 'apple' ? Icons.apple : Icons.alternate_email,
                color: FalcimColors.gold,
              ),
        title: Text(label),
        subtitle: notes.isEmpty ? null : Text(notes.join(' · ')),
        trailing: canUnlink
            ? TextButton(
                onPressed: _busy ? null : () => _unlink(provider, label),
                child: Text(l10n.acctUnlink),
              )
            : null,
      );
    }

    // Bağlı olan yöntem tekrar "eklenecek" gibi gösterilmez; e-posta bağlıysa
    // düğmesi ekleme değil DEĞİŞTİRME anlamına gelir ve ayrı durur.
    final addable = <Widget>[
      if (AuthConfig.appleEnabled && !linked.contains('apple'))
        _appleButton(l10n),
      if (AuthConfig.googleEnabled && !linked.contains('google'))
        _googleButton(l10n),
      if (!hasEmail) _emailButton(l10n.acctAddEmail),
    ];

    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              // Ayraç profildeki kart düzeniyle aynı; ayraçsız iki ListTile
              // tek bir blok gibi okunuyordu. Ayraç yalnızca ÖNCESİNDE
              // gerçekten çizilmiş bir satır varsa konur.
              for (final (index, provider) in _providerOrder.indexed)
                if (linked.contains(provider)) ...[
                  if (_providerOrder.take(index).any(linked.contains))
                    const Divider(height: 1),
                  tile(provider),
                ],
            ],
          ),
        ),
      ),
      _errorText(),
      const SizedBox(height: 24),
      if (_busy) ...[
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 24),
      ],
      if (addable.isNotEmpty) ...[
        Text(
          l10n.acctManageAdd,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 12),
        for (final button in addable) ...[button, const SizedBox(height: 12)],
      ],
      if (hasEmail) _emailButton(l10n.acctChangeEmailAddress),
    ];
  }

  /// Bağlı bir yöntemi çıkarır. Geri alınamaz bir kayıp değildir ama giriş
  /// yolunu kapatır — onay diyaloğu yıkıcı eylem rengiyle sorar.
  Future<void> _unlink(String provider, String label) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.acctUnlinkTitle(label)),
        content: Text(l10n.acctUnlinkBody),
        actionsOverflowButtonSpacing: 8,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: dangerDialogButtonStyle(),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.acctUnlink),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _busy) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    final outcome = await ref
        .read(authServiceProvider)
        .unlinkProvider(provider);
    if (!mounted) return;
    setState(() => _busy = false);

    // Başarıyı _handle'a bırakmak "yöntemin eklendi" mesajını gösterirdi.
    if (outcome != AuthOutcome.success) {
      _handle(outcome);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.acctUnlinkSuccess)));
  }

  List<Widget> _emailStep(AppLocalizations l10n) {
    return [
      TextField(
        controller: _emailController,
        focusNode: _emailFocus,
        autofocus: true,
        enabled: !_busy,
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.email],
        autocorrect: false,
        // labelText yazmaya başlayınca yukarı çıkar ama GÖRÜNÜR KALIR ve
        // alana semantik olarak bağlıdır; hintText yalnızca örnektir.
        decoration: InputDecoration(
          labelText: l10n.acctEmailHint,
          hintText: l10n.acctEmailPlaceholder,
        ),
        onSubmitted: (_) => _sendCode(resend: false),
      ),
      _errorText(),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : () => _sendCode(resend: false),
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(l10n.acctSendCode),
      ),
    ];
  }

  List<Widget> _codeStep(AppLocalizations l10n) {
    return [
      Text(
        _secondCode ? l10n.acctCodeSecond(_sentTo) : l10n.acctCodeSent(_sentTo),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _codeController,
        focusNode: _codeFocus,
        autofocus: true,
        enabled: !_busy,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        autofillHints: const [AutofillHints.oneTimeCode],
        maxLength: 6,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.headlineSmall?.copyWith(letterSpacing: 8),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          // Etiket, kod girilirken de üstte kalır — alanın ne olduğu kaybolmaz.
          labelText: l10n.acctCodeHint,
          counterText: '',
        ),
        // Kod tamamlanır tamamlanmaz doğrula: altı hane girmiş kullanıcının
        // "Doğrula"ya basmaktan başka niyeti yoktur ve SMS/e-posta otomatik
        // doldurma alanı doldurduğunda tek dokunuş bile gerekmez. Düğme yine
        // de duruyor — doğrulama başarısız olunca tekrar denemenin yolu o.
        onChanged: (value) {
          if (value.length == 6 && !_busy) _verifyCode();
        },
        onSubmitted: (_) => _verifyCode(),
      ),
      _errorText(),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: _busy ? null : _verifyCode,
        child: _busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(l10n.acctVerify),
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: _busy ? null : _popStep,
            child: Text(l10n.acctChangeEmail),
          ),
          TextButton(
            onPressed: (_busy || _resendIn > 0)
                ? null
                : () => _sendCode(resend: true),
            child: Text(
              _resendIn > 0 ? l10n.acctResendIn(_resendIn) : l10n.acctResend,
            ),
          ),
        ],
      ),
    ];
  }
}

/// Google'ın "G" işareti yerine geçen sade rozet — marka logosunu taklit
/// etmeden düğmeyi tanınır kılar (tema koyu, düz metin kaybolurdu).
class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      // Düğmenin kendi metni zaten "Google ile devam et" diyor; glif de
      // okunursa ekran okuyucu "G Google ile devam et" der.
      child: const ExcludeSemantics(
        child: Text(
          'G',
          style: TextStyle(
            color: Color(0xFF4285F4),
            fontSize: 14,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}
