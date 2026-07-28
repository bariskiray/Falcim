import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n.dart';
import '../../core/monetization_config.dart';
import '../../core/providers.dart';
import '../../shared/rewarded_ad_service.dart';
import '../../shared/widgets.dart';
import '../../core/theme.dart';
import 'purchase_service.dart';

/// Bir ürünün kredi başına fiyatı ve çıpaya göre avantaj yüzdesi.
///
/// Fiyatlar mağazadan (RevenueCat) canlı okunur — her ülkede yerel para
/// biriminde. Avantaj yüzdesi de bu canlı fiyatlardan hesaplanır; hardcode
/// edilmiş yüzde TL gibi ayrı yerelleştirilmiş fiyat listelerinde YANLIŞ
/// olurdu. Yüzde aşağı yuvarlanır — avantaj asla olduğundan büyük gösterilmez.
class _UnitPrice {
  const _UnitPrice({required this.perCredit, required this.currencyCode});

  final double perCredit;
  final String currencyCode;

  int? savingsVersus(_UnitPrice? anchor) {
    if (anchor == null || anchor.perCredit <= 0) return null;
    if (anchor.currencyCode != currencyCode) return null;
    final saved = ((1 - perCredit / anchor.perCredit) * 100).floor();
    // 5 puanın altı gürültü — rozet göstermeye değmez.
    return saved >= 5 ? saved : null;
  }
}

_UnitPrice? _unitPrice(Package? pkg, int units) {
  if (pkg == null || units <= 0) return null;
  final p = pkg.storeProduct;
  if (p.price <= 0) return null;
  return _UnitPrice(perCredit: p.price / units, currencyCode: p.currencyCode);
}

String _money(double value, String currencyCode, Locale locale) {
  try {
    return NumberFormat.simpleCurrency(
      locale: locale.toLanguageTag(),
      name: currencyCode,
    ).format(value);
  } catch (_) {
    return '${value.toStringAsFixed(2)} $currencyCode';
  }
}

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  final _adService = RewardedAdService();
  Map<String, Package> _packages = {};
  bool _loadingPackages = true;
  bool _purchasing = false;
  bool _adBusy = false;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _adService.load();
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    final pkgs = await ref.read(purchaseServiceProvider).loadPackages();
    if (mounted) {
      setState(() {
        _packages = pkgs;
        _loadingPackages = false;
      });
    }
  }

  @override
  void dispose() {
    _adService.dispose();
    super.dispose();
  }

  /// Kredi paketi ya da abonelik — hepsi product_id ile satın alınır.
  /// Kredi SUNUCUDA (revenuecat-webhook) yazılır; istemci bakiyeyi/aboneliği
  /// Realtime ve RevenueCat entitlement üzerinden görür.
  Future<void> _purchaseProduct(String productId) async {
    final pkg = _packages[productId];
    if (pkg == null) return;
    final l10n = context.l10n;
    setState(() => _purchasing = true);
    final result = await ref.read(purchaseServiceProvider).purchase(pkg);
    if (!mounted) return;
    setState(() => _purchasing = false);
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case BuyOutcome.success:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.payPurchaseSuccess)),
        );
        await _offerAccountProtection();
      case BuyOutcome.cancelled:
        break;
      case BuyOutcome.error:
        messenger.showSnackBar(SnackBar(content: Text(l10n.payPurchaseError)));
    }
  }

  /// Para harcandığı an, hesabı korumanın değeri kullanıcı için en somut
  /// hâldedir — davet için doğru yer burasıdır. Korunmuş hesapta hiç çıkmaz.
  Future<void> _offerAccountProtection() async {
    if (!mounted || !ref.read(isAnonymousProvider)) return;
    final l10n = context.l10n;
    final protect = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.acctAfterPurchaseTitle),
        content: Text(l10n.acctAfterPurchaseBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.acctLater),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.acctCardProtectTitle),
          ),
        ],
      ),
    );
    if (protect == true && mounted) context.push('/account');
  }

  Future<void> _restore() async {
    final l10n = context.l10n;
    setState(() => _restoring = true);
    final outcome = await ref.read(purchaseServiceProvider).restore();
    if (!mounted) return;
    setState(() => _restoring = false);
    final text = switch (outcome) {
      RestoreOutcome.restored => l10n.payRestoreDone,
      RestoreOutcome.nothingToRestore => l10n.payRestoreNone,
      RestoreOutcome.error => l10n.payRestoreError,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _watchAd() async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    final l10n = context.l10n;
    if (!_adService.isReady) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.payAdNotReady)));
      _adService.load();
      return;
    }
    setState(() => _adBusy = true);
    await _adService.show(
      userId: userId,
      onEarned: () {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.payAdThanks)));
        }
      },
    );
    if (mounted) setState(() => _adBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    final credits = profile?.credits ?? 0;
    final bonusFal = profile?.bonusFreeFal ?? 0;
    final premium = ref.watch(premiumProvider).value ?? false;
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final subsAvailable = subscriptionPlans.any(
      (p) => _packages.containsKey(p.productId),
    );

    // Tüm "avantaj" rozetlerinin referansı: 1 kredilik paketin birim fiyatı.
    final anchor = _unitPrice(_packages[kAnchorPackId], 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.payTitle),
        actions: [
          if (MonetizationConfig.purchasesEnabled)
            TextButton(
              onPressed: _restoring ? null : _restore,
              child: Text(l10n.payRestore),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Premium cüzdan hero'su: mistik görsel zemin, kredi bakiyesi onun
            // üzerinde durur. Ayrı dekoratif banner yerine tek işlevsel blok.
            Container(
              height: 172,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: FalcimColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: FalcimColors.goldDim),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/hero_paywall.webp',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          FalcimColors.bg.withValues(alpha: 0.15),
                          FalcimColors.bg.withValues(alpha: 0.55),
                          FalcimColors.bg.withValues(alpha: 0.92),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            const CreditIcon(size: 30),
                            const SizedBox(width: 12),
                            Text(
                              l10n.payCurrentCredits,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$credits',
                              style: Theme.of(context).textTheme.displaySmall
                                  ?.copyWith(color: FalcimColors.gold),
                            ),
                            if (bonusFal > 0) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.payBonusFal(bonusFal),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: FalcimColors.success),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Aktif abone: statü kartı + reklam kartını gizle (grind gerekmez).
            if (premium) ...[
              const SizedBox(height: 8),
              _PremiumBanner(),
              const SizedBox(height: 8),
            ] else ...[
              Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  l10n.payInfoLine,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 20),

              // ---- Reklam izle → +1 ücretsiz YAZILI fal ----
              // Bilinçli olarak kredi DEĞİL: 1 kredi = 1 sesli fal ve birim
              // maliyeti reklam gelirinin ~50 katı.
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  leading: const Icon(
                    Icons.ondemand_video_rounded,
                    size: 28,
                    color: FalcimColors.gold,
                  ),
                  title: Text(l10n.payWatchAd),
                  subtitle: Text(
                    l10n.payTwicePerDay,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  trailing: _adBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.play_circle_fill,
                          color: FalcimColors.gold,
                          size: 32,
                        ),
                  onTap: _adBusy ? null : _watchAd,
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ---- Abonelik (Falcım Premium) — yalnız abone değilse ----
            if (!premium &&
                MonetizationConfig.purchasesEnabled &&
                !_loadingPackages &&
                subsAvailable) ...[
              Text(
                l10n.paySubsTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  l10n.paySubsInfo,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 12),
              ...subscriptionPlans.map((plan) {
                final pkg = _packages[plan.productId];
                return _SubscriptionTile(
                  plan: plan,
                  creditsLabel: plan.period == 'week'
                      ? l10n.paySubCreditsWeek(plan.creditsPerPeriod)
                      : l10n.paySubCreditsMonth(plan.creditsPerPeriod),
                  pkg: pkg,
                  anchor: anchor,
                  locale: locale,
                  busy: _purchasing,
                  onTap: () => _purchaseProduct(plan.productId),
                );
              }),
              const SizedBox(height: 12),
              // Mağaza incelemesi için ZORUNLU: otomatik yenileme beyanı.
              Text(
                l10n.payAutoRenewNotice,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: FalcimColors.textDim),
              ),
              const SizedBox(height: 24),
            ],

            Text(
              l10n.payPacks,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),

            if (!MonetizationConfig.purchasesEnabled)
              _InfoCard(text: l10n.payComingSoon)
            else if (_loadingPackages)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ...creditPackages.map((cp) {
                final pkg = _packages[cp.productId];
                return _PackageTile(
                  cp: cp,
                  pkg: pkg,
                  anchor: anchor,
                  locale: locale,
                  busy: _purchasing,
                  onTap: () => _purchaseProduct(cp.productId),
                );
              }),

            if (MonetizationConfig.purchasesEnabled) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: _restoring ? null : _restore,
                  icon: _restoring
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.restore_rounded, size: 18),
                  label: Text(l10n.payRestoreLong),
                ),
              ),
              const _LegalLinks(),
            ],

            const SizedBox(height: 16),
            const EntertainmentDisclaimer(),
          ],
        ),
      ),
    );
  }
}

/// Kullanım Koşulları + Gizlilik Politikası bağlantıları.
///
/// App Store Yönergesi 3.1.2 abonelik satılan ekranda bu iki bağlantıyı ZORUNLU
/// kılar. URL'ler `--dart-define` ile geçilmediyse satır gizlenir; debug'da
/// uyarı basılır ki yayın öncesi gözden kaçmasın.
class _LegalLinks extends StatelessWidget {
  const _LegalLinks();

  Future<void> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (!LegalConfig.isConfigured) {
      assert(() {
        debugPrint(
          'UYARI: TERMS_URL / PRIVACY_URL tanımsız. Abonelik ekranında yasal '
          'bağlantılar olmadan App Store gönderimi REDDEDİLİR.',
        );
        return true;
      }());
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final style = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(decoration: TextDecoration.underline);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 20,
        runSpacing: 4,
        children: [
          TextButton(
            onPressed: () => _open(LegalConfig.termsUrl),
            child: Text(l10n.payTerms, style: style),
          ),
          TextButton(
            onPressed: () => _open(LegalConfig.privacyUrl),
            child: Text(l10n.payPrivacy, style: style),
          ),
        ],
      ),
    );
  }
}

/// Aktif abonelik statü kartı.
class _PremiumBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2A2140), Color(0xFF201A34)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: FalcimColors.gold, width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_awesome, color: FalcimColors.gold, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.payPremiumActive,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: FalcimColors.gold),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.payPremiumPerk,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Altın rozet (en popüler / en avantajlı / ücretsiz deneme).
class _Badge extends StatelessWidget {
  const _Badge(this.text, {this.filled = true});

  final String text;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: filled ? FalcimColors.gold : Colors.transparent,
        border: filled ? null : Border.all(color: FalcimColors.gold),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: filled ? const Color(0xFF241A05) : FalcimColors.gold,
        ),
      ),
    );
  }
}

class _SubscriptionTile extends StatelessWidget {
  const _SubscriptionTile({
    required this.plan,
    required this.creditsLabel,
    required this.pkg,
    required this.anchor,
    required this.locale,
    required this.busy,
    required this.onTap,
  });

  final SubscriptionPlan plan;
  final String creditsLabel;
  final Package? pkg;
  final _UnitPrice? anchor;
  final Locale locale;
  final bool busy;
  final VoidCallback onTap;

  /// Mağazada ücretsiz deneme tanımlıysa süresini yerelleştirilmiş metne çevirir.
  String? _trialLabel(AppLocalizations l10n) {
    final intro = pkg?.storeProduct.introductoryPrice;
    if (intro == null || intro.price > 0) return null;
    final n = intro.periodNumberOfUnits;
    return switch (intro.periodUnit) {
      PeriodUnit.day => l10n.payTrialDays(n),
      PeriodUnit.week => l10n.payTrialWeeks(n),
      PeriodUnit.month => l10n.payTrialMonths(n),
      _ => l10n.payTrialGeneric,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final available = pkg != null;
    final priceText = pkg?.storeProduct.priceString ?? '—';
    final unit = _unitPrice(pkg, plan.creditsPerPeriod);
    final savings = unit?.savingsVersus(anchor);
    final trial = _trialLabel(l10n);

    // Aylık planı haftalıkla kıyaslanabilir kılar.
    String? perWeek;
    if (pkg != null && plan.period == 'month') {
      perWeek = l10n.paySubPerWeek(
        _money(
          pkg!.storeProduct.price / plan.weeksPerPeriod,
          pkg!.storeProduct.currencyCode,
          locale,
        ),
      );
    }

    final subtitleParts = <String>[
      if (unit != null)
        l10n.payPerCredit(_money(unit.perCredit, unit.currencyCode, locale)),
      ?perWeek,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: available && !busy ? onTap : null,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FalcimColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: plan.bestValue
                    ? FalcimColors.gold
                    : FalcimColors.surfaceHigh,
                width: plan.bestValue ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  size: 28,
                  color: FalcimColors.gold,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            creditsLabel,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (plan.bestValue) _Badge(l10n.paySubBestValue),
                          if (trial != null) _Badge(trial, filled: false),
                          if (savings != null)
                            _Badge(
                              l10n.payPackDiscount(savings),
                              filled: false,
                            ),
                        ],
                      ),
                      if (subtitleParts.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitleParts.join(' · '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  priceText,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: FalcimColors.gold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.cp,
    required this.pkg,
    required this.anchor,
    required this.locale,
    required this.busy,
    required this.onTap,
  });

  final CreditPackage cp;
  final Package? pkg;
  final _UnitPrice? anchor;
  final Locale locale;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final available = pkg != null;
    final priceText = pkg?.storeProduct.priceString ?? '—';
    final unit = _unitPrice(pkg, cp.credits);
    final savings = unit?.savingsVersus(anchor);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: available && !busy ? onTap : null,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: FalcimColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: cp.popular
                    ? FalcimColors.gold
                    : FalcimColors.surfaceHigh,
                width: cp.popular ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.local_cafe_rounded,
                  size: 28,
                  color: FalcimColors.gold,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            l10n.payPackTitle(cp.credits),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (cp.popular) _Badge(l10n.payMostPopular),
                          if (savings != null)
                            _Badge(
                              l10n.payPackDiscount(savings),
                              filled: false,
                            ),
                        ],
                      ),
                      if (unit != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          l10n.payPerCredit(
                            _money(unit.perCredit, unit.currencyCode, locale),
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  priceText,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: FalcimColors.gold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: FalcimColors.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        ),
      ),
    );
  }
}
