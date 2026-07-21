import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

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
                            'Merhaba${profile?.displayName != null ? ', ${profile!.displayName}' : ''} 👋',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text('Bugün fincanında ne var?',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: FalcimColors.textDim)),
                        ],
                      ),
                    ),
                    const CreditBadge(),
                    IconButton(
                      onPressed: () => context.push('/history'),
                      icon: const Icon(Icons.history),
                    ),
                    IconButton(
                      onPressed: () => context.push('/profile'),
                      icon: const Icon(Icons.person_outline),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
                child: Text('Falcını Seç',
                    style: Theme.of(context).textTheme.headlineMedium),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 280,
                child: falcilar.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(
                    child: Text('Falcılar yüklenemedi',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ),
                  data: (list) => PageView.builder(
                    controller: _falciPageController,
                    itemCount: list.length,
                    onPageChanged: (i) => setState(() => _selectedFalci = i),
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
                child: FilledButton.icon(
                  onPressed: falcilar.value == null
                      ? null
                      : () {
                          final falci =
                              falcilar.requireValue[_selectedFalci];
                          context.push('/capture?falci=${falci.id}');
                        },
                  icon: const Text('☕', style: TextStyle(fontSize: 18)),
                  label: const Text('Falıma Baktır'),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .shimmer(duration: 2500.ms, color: Colors.white24),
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
                            Text('Son Falların',
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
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
                    child: Text(falci.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                        overflow: TextOverflow.ellipsis),
                  ),
                  if (falci.isPremium) ...[
                    const SizedBox(width: 6),
                    const Text('✨', style: TextStyle(fontSize: 16)),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(falci.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: FalcimColors.textDim)),
            ],
          ),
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
    final (label, color) = switch (fortune.status) {
      FortuneStatus.ready => ('Hazır', FalcimColors.success),
      FortuneStatus.pending ||
      FortuneStatus.processing =>
        ('Hazırlanıyor...', FalcimColors.gold),
      FortuneStatus.rejected => ('Fincan okunamadı', FalcimColors.textDim),
      FortuneStatus.failed => ('Hata', FalcimColors.danger),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => context.push('/reading/${fortune.id}'),
        leading: const Text('☕', style: TextStyle(fontSize: 26)),
        title: Text(
          DateFormat('d MMMM y, HH:mm', 'tr').format(fortune.createdAt.toLocal()),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(label,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: color)),
        trailing: const Icon(Icons.chevron_right, color: FalcimColors.textDim),
      ),
    );
  }
}
