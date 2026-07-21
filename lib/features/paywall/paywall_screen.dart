import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/monetization_config.dart';
import '../../core/providers.dart';
import '../../shared/rewarded_ad_service.dart';
import '../../shared/widgets.dart';
import '../../core/theme.dart';
import 'purchase_service.dart';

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

  Future<void> _buy(CreditPackage cp) async {
    final pkg = _packages[cp.productId];
    if (pkg == null) return;
    setState(() => _purchasing = true);
    final result = await ref.read(purchaseServiceProvider).purchase(pkg);
    if (!mounted) return;
    setState(() => _purchasing = false);
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case BuyOutcome.success:
        messenger.showSnackBar(const SnackBar(
          content: Text('Satın alma başarılı! Kredilerin birazdan yüklenecek.'),
        ));
      case BuyOutcome.cancelled:
        break;
      case BuyOutcome.error:
        messenger.showSnackBar(const SnackBar(
          content: Text('Satın alma tamamlanamadı, tekrar dener misin?'),
        ));
    }
  }

  Future<void> _watchAd() async {
    final userId = ref.read(currentUserProvider)?.id;
    if (userId == null) return;
    if (!_adService.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Reklam henüz hazır değil, birazdan tekrar dene.'),
      ));
      _adService.load();
      return;
    }
    setState(() => _adBusy = true);
    await _adService.show(
      userId: userId,
      onEarned: () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Teşekkürler! +1 kredin birazdan hesabına geçecek.'),
          ));
        }
      },
    );
    if (mounted) setState(() => _adBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final credits = ref.watch(profileProvider).value?.credits ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kredi Al'),
        actions: [
          if (MonetizationConfig.purchasesEnabled)
            TextButton(
              onPressed: () => ref.read(purchaseServiceProvider).restore(),
              child: const Text('Geri Yükle'),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2A2140), Color(0xFF1A1D31)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: FalcimColors.goldDim),
              ),
              child: Row(
                children: [
                  const Text('🪙', style: TextStyle(fontSize: 32)),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mevcut kredin',
                          style: Theme.of(context).textTheme.bodyMedium),
                      Text('$credits',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(color: FalcimColors.gold)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Text('1 fal = 1 kredi · her fal için 3 soru hakkı dahil',
                  style: Theme.of(context).textTheme.bodySmall),
            ),
            const SizedBox(height: 20),

            // ---- Reklam izle → +1 kredi ----
            Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                leading: const Text('🎬', style: TextStyle(fontSize: 28)),
                title: const Text('Reklam izle, +1 kredi kazan'),
                subtitle: Text('Günde en fazla iki kez',
                    style: Theme.of(context).textTheme.bodySmall),
                trailing: _adBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_circle_fill,
                        color: FalcimColors.gold, size: 32),
                onTap: _adBusy ? null : _watchAd,
              ),
            ),
            const SizedBox(height: 20),

            Text('Kredi Paketleri',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),

            if (!MonetizationConfig.purchasesEnabled)
              _InfoCard(
                text:
                    'Satın alma yakında aktif olacak. Şimdilik reklam izleyerek '
                    've günlük ücretsiz falınla kredi kazanabilirsin.',
              )
            else if (_loadingPackages)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ...creditPackages.map((cp) {
                final pkg = _packages[cp.productId];
                final priceText = pkg?.storeProduct.priceString ?? '—';
                return _PackageTile(
                  cp: cp,
                  priceText: priceText,
                  available: pkg != null,
                  busy: _purchasing,
                  onTap: () => _buy(cp),
                );
              }),

            const SizedBox(height: 16),
            const EntertainmentDisclaimer(),
          ],
        ),
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.cp,
    required this.priceText,
    required this.available,
    required this.busy,
    required this.onTap,
  });

  final CreditPackage cp;
  final String priceText;
  final bool available;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                color: cp.popular ? FalcimColors.gold : FalcimColors.surfaceHigh,
                width: cp.popular ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                const Text('☕', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(cp.title,
                              style: Theme.of(context).textTheme.titleLarge),
                          if (cp.popular) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: FalcimColors.gold,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text('En popüler',
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF241A05))),
                            ),
                          ],
                        ],
                      ),
                      if (cp.badge != null)
                        Text(cp.badge!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: FalcimColors.success)),
                    ],
                  ),
                ),
                Text(priceText,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: FalcimColors.gold)),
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
                child: Text(text,
                    style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
