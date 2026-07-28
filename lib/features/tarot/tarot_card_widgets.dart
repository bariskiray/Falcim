import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/l10n.dart';
import '../../core/tarot_deck.dart';
import '../../core/theme.dart';

/// Kartın en–boy oranı — deste görsellerinin (`assets/tarot/*.webp`) oranıyla
/// birebir aynı olmalı, yoksa illüstrasyon kırpılır.
const double kTarotCardRatio = 1.6;

/// Tarot kartının ÖN yüzü — kartı baştan sona kaplayan Rider–Waite–Smith
/// illüstrasyonu, üzerinde ince altın çerçeve ve altta gradyan üzerinde ad.
/// Ters kartta görsel 180° döner ve okunur bir "Ters" rozeti eklenir
/// (yön yalnız görselle değil, metinle de bildirilir — erişilebilirlik).
class TarotCardFace extends StatelessWidget {
  const TarotCardFace({
    super.key,
    required this.card,
    this.reversed = false,
    this.width = 110,
  });

  final TarotCard card;
  final bool reversed;
  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * kTarotCardRatio;
    final lang = Localizations.localeOf(context).languageCode;
    final radius = width * 0.075;
    final l10n = context.l10n;

    return Semantics(
      label: reversed
          ? '${card.name(lang)} — ${l10n.tarotReversed}'
          : card.name(lang),
      image: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: card.hue.withValues(alpha: 0.18),
              blurRadius: width * 0.16,
              spreadRadius: width * 0.005,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1) Kartı baştan sona kaplayan illüstrasyon (ters kartta 180°).
              ExcludeSemantics(
                child: RotatedBox(
                  quarterTurns: reversed ? 2 : 0,
                  child: Image.asset(
                    card.asset,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) =>
                        _FaceFallback(card: card, width: width),
                  ),
                ),
              ),

              // 2) Alt gradyan: kart adı okunur kalsın.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    width * 0.06,
                    width * 0.22,
                    width * 0.06,
                    width * 0.055,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        FalcimColors.bg.withValues(alpha: 0),
                        FalcimColors.bg.withValues(alpha: 0.55),
                        FalcimColors.bg.withValues(alpha: 0.92),
                        FalcimColors.bg.withValues(alpha: 0.97),
                      ],
                      stops: const [0, 0.35, 0.62, 1],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        card.roman,
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: width * 0.105,
                          height: 1,
                          color: FalcimColors.gold,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w700,
                          // Açık renkli illüstrasyonlarda da okunur kalsın.
                          shadows: [
                            Shadow(
                              color: FalcimColors.bg.withValues(alpha: 0.9),
                              blurRadius: width * 0.05,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: width * 0.018),
                      Text(
                        card.name(lang),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cormorantGaramond(
                          fontSize: width * 0.135,
                          height: 1.05,
                          color: FalcimColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3) Ters rozeti (yön metinle de bildirilir — erişilebilirlik).
              if (reversed)
                Positioned(
                  top: width * 0.05,
                  right: width * 0.05,
                  child: _ReversedBadge(width: width),
                ),

              // 4) En üstte ince altın çerçeve.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: FalcimColors.gold, width: 1.4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Görsel yüklenemezse (asset eksik/bozuk) kartın eski amblemli yüzü.
class _FaceFallback extends StatelessWidget {
  const _FaceFallback({required this.card, required this.width});

  final TarotCard card;
  final double width;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(FalcimColors.surfaceHigh, card.hue, 0.16)!,
            FalcimColors.bg,
          ],
        ),
      ),
      child: CustomPaint(
        painter: _CornerFlourishPainter(
          color: FalcimColors.gold.withValues(alpha: 0.5),
        ),
        child: Center(
          child: Icon(card.icon, size: width * 0.42, color: FalcimColors.gold),
        ),
      ),
    );
  }
}

class _ReversedBadge extends StatelessWidget {
  const _ReversedBadge({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.05,
        vertical: width * 0.015,
      ),
      decoration: BoxDecoration(
        color: FalcimColors.bg.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(width * 0.06),
        border: Border.all(color: FalcimColors.goldDim),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.swap_vert, size: width * 0.1, color: FalcimColors.gold),
          SizedBox(width: width * 0.02),
          Text(
            context.l10n.tarotReversedShort,
            style: TextStyle(
              fontSize: width * 0.088,
              color: FalcimColors.gold,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarot kartının ARKA yüzü — mistik altın madalyon (gece göğü zemin).
class TarotCardBack extends StatelessWidget {
  const TarotCardBack({super.key, this.width = 110});

  final double width;

  @override
  Widget build(BuildContext context) {
    final height = width * kTarotCardRatio;
    final radius = width * 0.075;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const RadialGradient(
          center: Alignment(0, -0.1),
          radius: 0.9,
          colors: [Color(0xFF2A2547), Color(0xFF141225)],
        ),
        border: Border.all(color: FalcimColors.gold, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: FalcimColors.lilac.withValues(alpha: 0.14),
            blurRadius: width * 0.14,
          ),
        ],
      ),
      child: CustomPaint(painter: _TarotBackPainter()),
    );
  }
}

/// Arka yüz süslemesi: iç altın çerçeve + merkezî ışın madalyonu + yıldız tozu.
class _TarotBackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = FalcimColors.gold;
    final center = Offset(size.width / 2, size.height / 2);
    final inset = size.width * 0.12;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        inset,
        inset,
        size.width - inset * 2,
        size.height - inset * 2,
      ),
      Radius.circular(size.width * 0.06),
    );
    final frame = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gold.withValues(alpha: 0.55);
    canvas.drawRRect(rrect, frame);

    // Merkezî ışın madalyonu
    final rOuter = size.width * 0.26;
    final rInner = size.width * 0.1;
    final ray = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = gold.withValues(alpha: 0.75);
    const rays = 12;
    for (var i = 0; i < rays; i++) {
      final a = (i / rays) * 2 * math.pi;
      final p1 = center + Offset(math.cos(a), math.sin(a)) * rInner;
      final p2 = center + Offset(math.cos(a), math.sin(a)) * rOuter;
      canvas.drawLine(p1, p2, ray);
    }
    canvas.drawCircle(
      center,
      rInner,
      Paint()
        ..color = gold.withValues(alpha: 0.9)
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      rInner * 0.5,
      Paint()..color = const Color(0xFF141225),
    );
    canvas.drawCircle(
      center,
      rOuter,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = gold.withValues(alpha: 0.5),
    );

    // Dört köşe yıldız tozu
    final star = Paint()..color = gold.withValues(alpha: 0.7);
    for (final f in const [
      Offset(0.28, 0.16),
      Offset(0.72, 0.16),
      Offset(0.28, 0.84),
      Offset(0.72, 0.84),
    ]) {
      _diamond(
        canvas,
        Offset(f.dx * size.width, f.dy * size.height),
        size.width * 0.022,
        star,
      );
    }
  }

  void _diamond(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r * 2)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r * 2)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_TarotBackPainter oldDelegate) => false;
}

/// Kart yüzünün köşelerine ince baklava süsü.
class _CornerFlourishPainter extends CustomPainter {
  _CornerFlourishPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final m = size.width * 0.09;
    final r = size.width * 0.016;
    for (final c in [
      Offset(m, m),
      Offset(size.width - m, m),
      Offset(m, size.height - m),
      Offset(size.width - m, size.height - m),
    ]) {
      final path = Path()
        ..moveTo(c.dx, c.dy - r * 2)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx, c.dy + r * 2)
        ..lineTo(c.dx - r, c.dy)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_CornerFlourishPainter oldDelegate) => false;
}

/// Arka yüzden ön yüze 3B çevrilen kart. [revealed] true olunca çevrilir;
/// hareket kısıtlıysa (WCAG reduced-motion) anında yüzü gösterir.
class FlipTarotCard extends StatefulWidget {
  const FlipTarotCard({
    super.key,
    required this.revealed,
    required this.width,
    this.card,
    this.reversed = false,
  });

  final bool revealed;
  final double width;

  /// Yüz gösterilecekse kart; null ise yalnız arka yüz.
  final TarotCard? card;
  final bool reversed;

  @override
  State<FlipTarotCard> createState() => _FlipTarotCardState();
}

class _FlipTarotCardState extends State<FlipTarotCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void initState() {
    super.initState();
    if (widget.revealed) _c.value = 1;
  }

  @override
  void didUpdateWidget(FlipTarotCard old) {
    super.didUpdateWidget(old);
    if (widget.revealed && !old.revealed) {
      if (context.reduceMotion) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    } else if (!widget.revealed && old.revealed) {
      if (context.reduceMotion) {
        _c.value = 0;
      } else {
        _c.reverse();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final back = TarotCardBack(width: widget.width);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final showFace = t >= 0.5 && widget.card != null;
        final child = showFace
            ? Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..rotateY(math.pi),
                child: TarotCardFace(
                  card: widget.card!,
                  reversed: widget.reversed,
                  width: widget.width,
                ),
              )
            : back;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(t * math.pi),
          child: child,
        );
      },
    );
  }
}

/// Bir açılımın pozisyon etiketleri (dile göre).
List<String> tarotPositionLabels(AppLocalizations l10n, TarotSpread spread) {
  return switch (spread) {
    TarotSpread.single => [l10n.tarotPosDay],
    TarotSpread.threeCard => [
      l10n.tarotPosPast,
      l10n.tarotPosPresent,
      l10n.tarotPosFuture,
    ],
    TarotSpread.love => [
      l10n.tarotPosYou,
      l10n.tarotPosPartner,
      l10n.tarotPosRelationship,
    ],
  };
}

/// Açılımın okunabilir adı (dile göre).
String tarotSpreadName(AppLocalizations l10n, TarotSpread spread) {
  return switch (spread) {
    TarotSpread.single => l10n.tarotSpreadSingle,
    TarotSpread.threeCard => l10n.tarotSpreadThree,
    TarotSpread.love => l10n.tarotSpreadLove,
  };
}
