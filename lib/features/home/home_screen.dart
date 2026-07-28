import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/l10n.dart';
import '../../core/models/falci.dart';
import '../../core/models/fortune.dart';
import '../../core/providers.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';

final _recentFortunesProvider = FutureProvider<List<Fortune>>(
  (ref) => ref.watch(fortuneRepositoryProvider).myFortunes(limit: 3),
);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _falciPageController = PageController(viewportFraction: 0.72);
  int _selectedFalci = 0;

  @override
  void dispose() {
    _falciPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).value;
    final falcilar = ref.watch(falcilarProvider);
    final recent = ref.watch(_recentFortunesProvider);
    final l10n = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile?.displayName != null
                                ? l10n.homeGreetingNamed(profile!.displayName!)
                                : l10n.homeGreeting,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(
                            l10n.homeSubtitle,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: FalcimColors.textDim),
                          ),
                        ],
                      ),
                    ),
                    const CreditBadge(),
                    IconButton(
                      onPressed: () => context.push('/history'),
                      icon: const Icon(Icons.history),
                      tooltip: l10n.profHistory,
                    ),
                    IconButton(
                      onPressed: () => context.push('/profile'),
                      icon: const Icon(Icons.person_outline),
                      tooltip: l10n.profTitle,
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Text(
                  l10n.homeChooseFalci,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 280,
                child: falcilar.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text(
                      l10n.homeFalcilarError,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  data: (list) => PageView.builder(
                    controller: _falciPageController,
                    itemCount: list.length,
                    onPageChanged: (i) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedFalci = i);
                    },
                    itemBuilder: (context, i) => _FalciCard(
                      falci: list[i],
                      selected: i == _selectedFalci,
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Builder(
                  builder: (context) {
                    void go(String route) {
                      if (falcilar.value == null) return;
                      HapticFeedback.mediumImpact();
                      final falci = falcilar.requireValue[_selectedFalci];
                      context.push('$route?falci=${falci.id}');
                    }

                    final ready = falcilar.value != null;
                    // İki eşit yükseklikli poster kutu (her ikisi de 150px).
                    return Row(
                      children: [
                        Expanded(
                          child: _ExperienceTile(
                            title: l10n.homeCoffeeTitle,
                            subtitle: l10n.homeCoffeeSub,
                            backgroundAsset: 'assets/images/tile_coffee.webp',
                            onTap: ready ? () => go('/capture') : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ExperienceTile(
                            title: l10n.homeTarotTitle,
                            subtitle: l10n.homeTarotSub,
                            highlight: true,
                            backgroundAsset: 'assets/images/tile_tarot.webp',
                            onTap: ready ? () => go('/tarot') : null,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: recent.when(
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
                data: (fortunes) => fortunes.isEmpty
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.homeRecentReadings,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 12),
                            ...fortunes.map((f) => _RecentFortuneTile(f)),
                          ],
                        ),
                      ),
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: EntertainmentDisclaimer(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FalciCard extends StatelessWidget {
  const _FalciCard({required this.falci, required this.selected});

  final Falci falci;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: selected ? 1.0 : 0.9,
      duration: const Duration(milliseconds: 220),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: selected ? FalcimColors.gold : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FalciAvatar(falci: falci, size: 110),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      falci.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (falci.isPremium) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: FalcimColors.gold,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                falci.title,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: FalcimColors.textDim),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ana ekrandaki iki deneyim girişinden biri (Kahve Falı / Tarot).
class _ExperienceTile extends StatelessWidget {
  const _ExperienceTile({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.backgroundAsset,
    this.highlight = false,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Karta zemin olan AI üretimi atmosferik görsel (dekoratif). Yüklenemezse
  /// düz yüzey rengine düşer.
  final String? backgroundAsset;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Container(
        height: 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: FalcimColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlight ? FalcimColors.gold : FalcimColors.surfaceHigh,
            width: highlight ? 1.4 : 1,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (backgroundAsset != null)
              Image.asset(
                backgroundAsset!,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            // Poster kutu: görsel tüm kartı kaplar; başlık altta, aşağıdan
            // yukarı koyu gradyan üzerinde durur. Metafor tekrarı olmasın diye
            // ayrı leading ikon yok — temayı görselin kendisi anlatıyor.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    FalcimColors.bg.withValues(alpha: 0.55),
                    FalcimColors.bg.withValues(alpha: 0.94),
                  ],
                  stops: const [0.3, 0.62, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: Theme.of(context).textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (highlight) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: FalcimColors.gold,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: FalcimColors.text),
                  ),
                ],
              ),
            ),
            // Ripple/dokunma katmanı en üstte — görselin üzerinde görünür.
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentFortuneTile extends StatelessWidget {
  const _RecentFortuneTile(this.fortune);

  final Fortune fortune;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (label, color) = switch (fortune.status) {
      FortuneStatus.ready => (l10n.statusReady, FalcimColors.success),
      FortuneStatus.pending ||
      FortuneStatus.processing => (l10n.statusPreparing, FalcimColors.gold),
      FortuneStatus.rejected => (
        l10n.statusCupUnreadable,
        FalcimColors.textDim,
      ),
      FortuneStatus.failed => (l10n.statusError, FalcimColors.danger),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => context.push('/reading/${fortune.id}'),
        leading: Icon(
          fortune.isTarot ? Icons.style_rounded : Icons.local_cafe_rounded,
          size: 26,
          color: FalcimColors.gold,
        ),
        title: Text(
          DateFormat(
            'd MMMM y, HH:mm',
            Localizations.localeOf(context).languageCode,
          ).format(fortune.createdAt.toLocal()),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
        trailing: const Icon(Icons.chevron_right, color: FalcimColors.textDim),
      ),
    );
  }
}
