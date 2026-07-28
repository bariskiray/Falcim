import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/models/fortune.dart';
import '../../core/repositories.dart';
import '../../core/tarot_deck.dart';
import '../../core/theme.dart';
import 'tarot_card_widgets.dart';

/// Kart çekme ekranına taşınan parametreler.
class TarotDrawArgs {
  const TarotDrawArgs({
    required this.falciId,
    required this.spread,
    required this.premium,
    this.intention,
  });

  final String falciId;
  final TarotSpread spread;
  final bool premium;
  final String? intention;
}

/// Kart çekme ritüeli: karıştırılmış yelpazeden niyetle N kart seçilir,
/// her seçim yavaşça çevrilip açılır. Rastgelelik tamamen istemcide gerçekleşir.
class TarotDrawScreen extends ConsumerStatefulWidget {
  const TarotDrawScreen({super.key, required this.args});

  final TarotDrawArgs args;

  @override
  ConsumerState<TarotDrawScreen> createState() => _TarotDrawScreenState();
}

class _TarotDrawScreenState extends ConsumerState<TarotDrawScreen> {
  late final int _count = widget.args.spread.cardCount;
  late final int _poolSize = _count == 1 ? 5 : 7;

  /// Önceden çekilmiş kartlar (seçim sırasına göre açığa çıkar).
  late final List<({TarotCard card, bool reversed})> _drawn = drawTarot(_count);

  late final List<bool> _used = List.filled(_poolSize, false);
  late final List<({TarotCard card, bool reversed})?> _slots = List.filled(
    _count,
    null,
  );
  int _picked = 0;
  bool _submitting = false;

  bool get _complete => _picked >= _count;

  void _pick(int poolIndex) {
    if (_used[poolIndex] || _complete || _submitting) return;
    HapticFeedback.selectionClick();
    setState(() {
      _used[poolIndex] = true;
      _slots[_picked] = _drawn[_picked];
      _picked++;
    });
    if (_complete) HapticFeedback.lightImpact();
  }

  Future<void> _submit() async {
    if (!_complete || _submitting) return;
    HapticFeedback.mediumImpact();
    setState(() => _submitting = true);
    final cards = [
      for (var i = 0; i < _drawn.length; i++)
        DrawnCard(id: _drawn[i].card.id, reversed: _drawn[i].reversed, pos: i),
    ];
    try {
      final fortuneId = await ref
          .read(fortuneRepositoryProvider)
          .createTarotReading(
            falciId: widget.args.falciId,
            spread: widget.args.spread,
            cards: cards,
            intention: widget.args.intention,
            premium: widget.args.premium,
          );
      if (mounted) context.pushReplacement('/reading/$fortuneId');
    } catch (_) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.capSubmitError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final labels = tarotPositionLabels(l10n, widget.args.spread);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tarotDrawTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              // ---- Yönerge + ilerleme ----
              Text(
                _complete
                    ? l10n.tarotDrawDone
                    : l10n.tarotDrawInstruction(_count),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.tarotDrawProgress(_picked, _count),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: FalcimColors.gold),
              ),
              const SizedBox(height: 20),

              // ---- Açığa çıkan kartlar (pozisyon etiketli) ----
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _count; i++)
                          _RevealSlot(
                            width: _slotWidth(context),
                            filled: _slots[i],
                            label: i < labels.length ? labels[i] : '',
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // ---- Karıştırılmış yelpaze ----
              if (!_complete)
                _Fan(
                  poolSize: _poolSize,
                  used: _used,
                  enabled: !_complete && !_submitting,
                  onPick: _pick,
                )
              else
                const SizedBox(height: 8),

              const SizedBox(height: 16),

              // ---- CTA / ipucu ----
              if (_complete)
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome, size: 20),
                  label: Text(l10n.tarotReveal),
                )
              else
                Text(
                  l10n.tarotTapToPick,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
      ),
    );
  }

  double _slotWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (_count == 1) return 132;
    return ((w - 40) / _count - 12).clamp(78.0, 108.0);
  }
}

/// Açığa çıkan kart yuvası: dolduysa çevrilmiş kart, boşsa dingin bir taslak.
class _RevealSlot extends StatelessWidget {
  const _RevealSlot({
    required this.width,
    required this.filled,
    required this.label,
  });

  final double width;
  final ({TarotCard card, bool reversed})? filled;
  final String label;

  @override
  Widget build(BuildContext context) {
    final height = width * kTarotCardRatio;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: width,
            height: height,
            child: filled != null
                ? FlipTarotCard(
                    revealed: true,
                    width: width,
                    card: filled!.card,
                    reversed: filled!.reversed,
                  )
                : DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(width * 0.075),
                      border: Border.all(
                        color: FalcimColors.surfaceHigh,
                        width: 1.4,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.auto_awesome,
                        color: FalcimColors.surfaceHigh,
                        size: width * 0.3,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: width + 10,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: filled != null
                    ? FalcimColors.gold
                    : FalcimColors.textDim,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aşağıda duran, karıştırılmış yüzü kapalı kart yelpazesi.
class _Fan extends StatelessWidget {
  const _Fan({
    required this.poolSize,
    required this.used,
    required this.enabled,
    required this.onPick,
  });

  final int poolSize;
  final List<bool> used;
  final bool enabled;
  final void Function(int) onPick;

  @override
  Widget build(BuildContext context) {
    const cardW = 64.0;
    const cardH = cardW * kTarotCardRatio;
    const maxAngle = 0.30;
    const arc = 18.0;

    return LayoutBuilder(
      builder: (context, c) {
        final n = poolSize;
        final available = (c.maxWidth - cardW).clamp(0.0, double.infinity);
        // Yelpazenin toplam genişliği ekrana sığsın (kart başına ~0.62·genişlik).
        final spread = available.clamp(0.0, cardW * 0.62 * (n - 1));
        // Her kart merkezden dışa doğru kaydırılır.
        Widget card(int i) {
          final frac = n == 1 ? 0.0 : (i / (n - 1) - 0.5); // -0.5..0.5
          final angle = frac * 2 * maxAngle;
          final dx = frac * spread;
          final dy = frac.abs() * arc * 2;
          final isUsed = used[i];
          return Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.rotate(
              angle: angle,
              alignment: Alignment.bottomCenter,
              child: AnimatedOpacity(
                opacity: isUsed ? 0.22 : 1,
                duration: const Duration(milliseconds: 260),
                child: IgnorePointer(
                  ignoring: isUsed || !enabled,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onPick(i),
                    child: const TarotCardBack(width: cardW),
                  ),
                ),
              ),
            ),
          );
        }

        return SizedBox(
          height: cardH + arc * 2 + 8,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [for (var i = 0; i < n; i++) card(i)],
          ),
        );
      },
    );
  }
}
