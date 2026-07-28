import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/models/falci.dart';
import '../../core/models/fortune.dart';
import '../../core/repositories.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';
import 'fal_player_view.dart';

final fortuneStreamProvider = StreamProvider.family
    .autoDispose<Fortune?, String>(
      (ref, id) => ref.watch(fortuneRepositoryProvider).watchFortune(id),
    );

class ReadingScreen extends ConsumerWidget {
  const ReadingScreen({super.key, required this.fortuneId});

  final String fortuneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fortuneAsync = ref.watch(fortuneStreamProvider(fortuneId));
    final falcilar = ref.watch(falcilarProvider).value;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.readingTitle),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.commonClose,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
      ),
      body: SafeArea(
        child: fortuneAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => _ErrorView(
            emoji: '🌫️',
            title: l10n.readingErrorTitle,
            message: l10n.readingErrorMsg,
            actionLabel: l10n.commonHome,
            onAction: () => context.go('/home'),
          ),
          data: (fortune) {
            if (fortune == null) {
              return _ErrorView(
                emoji: '🌫️',
                title: l10n.readingNotFoundTitle,
                message: l10n.readingNotFoundMsg,
                actionLabel: l10n.commonHome,
                onAction: () => context.go('/home'),
              );
            }
            final falci = falcilar
                ?.where((f) => f.id == fortune.falciId)
                .firstOrNull;
            // Yeniden dene rotası fal türüne göre (kahve → foto, tarot → açılım).
            final retryRoute =
                '${fortune.isTarot ? '/tarot' : '/capture'}?falci=${fortune.falciId}';
            return switch (fortune.status) {
              FortuneStatus.pending || FortuneStatus.processing =>
                _RitualWaitView(falci: falci, isTarot: fortune.isTarot),
              FortuneStatus.ready => FalPlayerView(
                fortune: fortune,
                falci: falci,
              ),
              FortuneStatus.rejected => _ErrorView(
                emoji: fortune.isTarot ? '🌫️' : '🫖',
                title: l10n.readingRejectedTitle,
                message: fortune.errorReason ?? l10n.readingRejectedMsg,
                note: l10n.readingRefunded,
                actionLabel: fortune.isTarot
                    ? l10n.tarotNewSpread
                    : l10n.readingNewPhoto,
                onAction: () => context.pushReplacement(retryRoute),
              ),
              FortuneStatus.failed =>
                fortune.errorReason == 'no_credit'
                    ? _ErrorView(
                        emoji: '🪙',
                        title: l10n.readingNoCreditTitle,
                        message: l10n.readingNoCreditMsg,
                        actionLabel: l10n.creditsGet,
                        onAction: () => context.push('/paywall'),
                      )
                    : fortune.errorReason == 'daily_used'
                    ? _ErrorView(
                        emoji: fortune.isTarot ? '🔮' : '☕',
                        title: l10n.readingDailyUsedTitle,
                        message: l10n.readingDailyUsedMsg,
                        actionLabel: l10n.readingGetPremium,
                        onAction: () => context.pushReplacement(retryRoute),
                      )
                    : _ErrorView(
                        emoji: '🌩️',
                        title: l10n.readingFailedTitle,
                        message: l10n.readingFailedMsg,
                        actionLabel: l10n.commonHome,
                        onAction: () => context.go('/home'),
                      ),
            };
          },
        ),
      ),
    );
  }
}

List<String> _ritualPhrases(AppLocalizations l10n, bool isTarot) => isTarot
    ? [
        l10n.tarotRitual1,
        l10n.tarotRitual2,
        l10n.tarotRitual3,
        l10n.tarotRitual4,
      ]
    : [
        l10n.ritualPhrase1,
        l10n.ritualPhrase2,
        l10n.ritualPhrase3,
        l10n.ritualPhrase4,
        l10n.ritualPhrase5,
        l10n.ritualPhrase6,
      ];

class _RitualWaitView extends StatefulWidget {
  const _RitualWaitView({this.falci, this.isTarot = false});

  final Falci? falci;
  final bool isTarot;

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
      setState(
        () => _phraseIndex = (_phraseIndex + 1) % (widget.isTarot ? 4 : 6),
      );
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
    final l10n = context.l10n;
    final falciName = widget.falci?.name ?? l10n.readingYourFalci;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.falci != null)
            Builder(
              builder: (context) {
                final avatar = FalciAvatar(falci: widget.falci!, size: 130);
                // Nefes alma animasyonu hareket kısıtlıysa durur.
                return context.reduceMotion
                    ? avatar
                    : avatar
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scale(
                            begin: const Offset(0.96, 0.96),
                            end: const Offset(1.04, 1.04),
                            duration: 1600.ms,
                            curve: Curves.easeInOut,
                          );
              },
            )
          else
            const ExcludeSemantics(
              child: Text('🔮', style: TextStyle(fontSize: 80)),
            ),
          const SizedBox(height: 32),
          Text(
            widget.isTarot
                ? l10n.tarotReadingCards(falciName)
                : l10n.readingLookingAtCup(falciName),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Text(
              _ritualPhrases(l10n, widget.isTarot)[_phraseIndex],
              key: ValueKey(_phraseIndex),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: FalcimColors.textDim),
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
              l10n.readingTooLong,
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
          ExcludeSemantics(
            child: Text(emoji, style: const TextStyle(fontSize: 64)),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(
              note!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: FalcimColors.success),
            ),
          ],
          const SizedBox(height: 32),
          FilledButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}
