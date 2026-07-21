import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/falci.dart';
import '../../core/models/fortune.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';
import 'fal_player_view.dart';

final fortuneStreamProvider =
    StreamProvider.family.autoDispose<Fortune?, String>(
  (ref, id) => ref.watch(fortuneRepositoryProvider).watchFortune(id),
);

class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key, required this.fortuneId});

  final String fortuneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fortuneAsync = ref.watch(fortuneStreamProvider(fortuneId));
    final falcilar = ref.watch(falcilarProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Falın'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: fortuneAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorView(
            emoji: '🌫️',
            title: 'Bir şeyler ters gitti',
            message: 'Falına ulaşılamadı. Tekrar dener misin?',
            actionLabel: 'Ana Sayfa',
            onAction: () => context.go('/home'),
          ),
          data: (fortune) {
            if (fortune == null) {
              return _ErrorView(
                emoji: '🌫️',
                title: 'Fal bulunamadı',
                message: 'Bu fal kaydına ulaşılamadı.',
                actionLabel: 'Ana Sayfa',
                onAction: () => context.go('/home'),
              );
            }
            final falci = falcilar
                ?.where((f) => f.id == fortune.falciId)
                .firstOrNull;
            return switch (fortune.status) {
              FortuneStatus.pending ||
              FortuneStatus.processing =>
                _RitualWaitView(falci: falci),
              FortuneStatus.ready =>
                FalPlayerView(fortune: fortune, falci: falci),
              FortuneStatus.rejected => _ErrorView(
                  emoji: '🫖',
                  title: 'Fincan okunamadı',
                  message: fortune.errorReason ??
                      'Fotoğrafta kahve fincanı göremedim. Hakkın iade edildi.',
                  note: 'Fal hakkın iade edildi.',
                  actionLabel: 'Yeni Fotoğraf Çek',
                  onAction: () => context
                      .pushReplacement('/capture?falci=${fortune.falciId}'),
                ),
              FortuneStatus.failed => fortune.errorReason == 'no_credit'
                  ? _ErrorView(
                      emoji: '🪙',
                      title: 'Kredin bitti',
                      message:
                          'Premium fal için kredi paketlerine göz at.',
                      actionLabel: 'Kredi Al',
                      onAction: () => context.push('/paywall'),
                    )
                  : fortune.errorReason == 'daily_used'
                  ? _ErrorView(
                      emoji: '☕',
                      title: 'Bugünkü ücretsiz falını kullandın',
                      message:
                          'Yarın yeni bir standart fal seni bekliyor. Bugün dilersen '
                          'Premium fal (sesli, 3 sorulu) baktırabilirsin.',
                      actionLabel: 'Premium Fal Baktır',
                      onAction: () => context
                          .pushReplacement('/capture?falci=${fortune.falciId}'),
                    )
                  : _ErrorView(
                      emoji: '🌩️',
                      title: 'Falcın fincana odaklanamadı',
                      message:
                          'Teknik bir sorun oldu. Harcadığın hak iade edildi; '
                          'birazdan tekrar dene.',
                      actionLabel: 'Ana Sayfa',
                      onAction: () => context.go('/home'),
                    ),
            };
          },
        ),
      ),
    );
  }
}

const _ritualPhrases = [
  'Fincanını eline aldı...',
  'Telveler yavaş yavaş dile geliyor...',
  'Fincanı çeviriyor, desenlere bakıyor...',
  'Semboller belirmeye başladı...',
  'Tabağa yapışan kısmetine bakıyor...',
  'Son bir kez dibine bakıyor...',
];

class _RitualWaitView extends StatefulWidget {
  const _RitualWaitView({this.falci});

  final Falci? falci;

  @override
  State<_RitualWaitView> createState() => _RitualWaitViewState();
}

class _RitualWaitViewState extends State<_RitualWaitView> {
  int _phraseIndex = 0;
  bool _tooLong = false;
  Timer? _phraseTimer;
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    _phraseTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      setState(() => _phraseIndex = (_phraseIndex + 1) % _ritualPhrases.length);
    });
    // 120 sn'de hâlâ hazır değilse kullanıcıyı bilgilendir
    _timeoutTimer = Timer(const Duration(seconds: 120), () {
      if (mounted) setState(() => _tooLong = true);
    });
  }

  @override
  void dispose() {
    _phraseTimer?.cancel();
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final falciName = widget.falci?.name ?? 'Falcın';
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.falci != null)
            FalciAvatar(falci: widget.falci!, size: 130)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(0.96, 0.96),
                  end: const Offset(1.04, 1.04),
                  duration: 1600.ms,
                  curve: Curves.easeInOut,
                )
          else
            const Text('🔮', style: TextStyle(fontSize: 80)),
          const SizedBox(height: 32),
          Text('$falciName fincanına bakıyor',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Text(
              _ritualPhrases[_phraseIndex],
              key: ValueKey(_phraseIndex),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: FalcimColors.textDim),
            ),
          ),
          const SizedBox(height: 40),
          const SizedBox(
            width: 160,
            child: LinearProgressIndicator(
              minHeight: 3,
              backgroundColor: FalcimColors.surfaceHigh,
            ),
          ),
          if (_tooLong) ...[
            const SizedBox(height: 32),
            Text(
              'Normalden uzun sürüyor. Bekleyebilir ya da daha sonra '
              '"Son Falların" bölümünden dönebilirsin — falın hazır olunca '
              'burada olacak.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.emoji,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.note,
  });

  final String emoji;
  final String title;
  final String message;
  final String? note;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 64)),
          const SizedBox(height: 20),
          Text(title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note!,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: FalcimColors.success)),
          ],
          const SizedBox(height: 32),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
