import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n.dart';
import '../core/models/falci.dart';
import '../core/providers.dart';
import '../core/theme.dart';

/// Falcı avatarı: gerçek portre görseli varsa onu, yoksa mistik çizimli
/// madalyonu (gradyan disk + altın halka + yıldız tozu + odak simge) gösterir.
class FalciAvatar extends StatelessWidget {
  const FalciAvatar({
    super.key,
    required this.falci,
    this.size = 96,
    this.glow = true,
  });

  final Falci falci;
  final double size;

  /// Dışa vuran yumuşak ışıma (liste/kart bağlamında kapatılabilir).
  final bool glow;

  ({List<Color> disc, Color aura}) get _palette => switch (falci.id) {
    'zuhal' => (
      disc: const [Color(0xFF3B2E5A), Color(0xFF161327)],
      aura: const Color(0xFF9B7BD6),
    ),
    'esma' => (
      disc: const [Color(0xFF6B4A1E), Color(0xFF2C2113)],
      aura: const Color(0xFFE0A85B),
    ),
    _ => (
      disc: const [Color(0xFF3A2E1A), Color(0xFF241A0A)],
      aura: FalcimColors.gold,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final p = _palette;

    // Gerçek portre bundle'da varsa onu kullan; yoksa çizime düş.
    final asset = falci.avatarAsset;
    final Widget face = asset != null
        ? ClipOval(
            child: Image.asset(
              asset,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  _MedallionFace(falci: falci, size: size, palette: p),
            ),
          )
        : _MedallionFace(falci: falci, size: size, palette: p);

    return Semantics(
      image: true,
      label: falci.name,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: glow
              ? [
                  BoxShadow(
                    color: p.aura.withValues(alpha: 0.34),
                    blurRadius: size * 0.28,
                    spreadRadius: size * 0.02,
                  ),
                ]
              : null,
          border: Border.all(color: FalcimColors.gold, width: 2),
        ),
        child: face,
      ),
    );
  }
}

/// Çizimli madalyon yüzü: radyal gradyan + yıldız tozu + odak simge.
class _MedallionFace extends StatelessWidget {
  const _MedallionFace({
    required this.falci,
    required this.size,
    required this.palette,
  });

  final Falci falci;
  final double size;
  final ({List<Color> disc, Color aura}) palette;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.2, -0.35),
          radius: 0.95,
          colors: palette.disc,
        ),
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _StardustPainter(seed: falci.id, tint: palette.aura),
        child: Center(
          child: Text(
            falci.emoji,
            style: TextStyle(
              fontSize: size * 0.44,
              shadows: [
                Shadow(
                  color: palette.aura.withValues(alpha: 0.6),
                  blurRadius: size * 0.12,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Madalyon zeminine serpiştirilen küçük altın yıldız/parıltılar.
class _StardustPainter extends CustomPainter {
  _StardustPainter({required this.seed, required this.tint});

  final String seed;
  final Color tint;

  // id'e göre sabit konumlar (normalize 0..1) — her açılışta aynı görünsün.
  static const _points = <String, List<(double, double, double)>>{
    'zuhal': [
      (0.20, 0.24, 1.6),
      (0.78, 0.30, 2.2),
      (0.30, 0.74, 1.4),
      (0.72, 0.70, 1.8),
      (0.50, 0.16, 1.2),
      (0.84, 0.54, 1.3),
    ],
    'esma': [
      (0.24, 0.30, 1.5),
      (0.76, 0.34, 1.7),
      (0.28, 0.70, 1.2),
      (0.74, 0.66, 1.4),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final pts = _points[seed] ?? _points['esma']!;
    final paint = Paint()..color = tint.withValues(alpha: 0.85);
    for (final (nx, ny, r) in pts) {
      _star(
        canvas,
        Offset(nx * size.width, ny * size.height),
        r * size.width / 96,
        paint,
      );
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    // Dört uçlu ışıltı: iki ince baklava.
    final path = Path()
      ..moveTo(c.dx, c.dy - r * 2)
      ..lineTo(c.dx + r * 0.5, c.dy)
      ..lineTo(c.dx, c.dy + r * 2)
      ..lineTo(c.dx - r * 0.5, c.dy)
      ..close()
      ..moveTo(c.dx - r * 2, c.dy)
      ..lineTo(c.dx, c.dy + r * 0.5)
      ..lineTo(c.dx + r * 2, c.dy)
      ..lineTo(c.dx, c.dy - r * 0.5)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_StardustPainter old) =>
      old.seed != seed || old.tint != tint;
}

/// Bespoke altın kredi jetonu — 🪙 emojisinin yerine geçen, platformlar arası
/// tutarlı vektör glif (radyal altın + mistik yıldız). Kredi metaforunu korur.
class CreditIcon extends StatelessWidget {
  const CreditIcon({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF4D688), Color(0xFFC79233)],
        ),
      ),
      child: Icon(
        Icons.star_rounded,
        size: size * 0.66,
        color: const Color(0xFF3A2A08),
      ),
    );
  }
}

/// Kredi bakiyesi rozeti — profil akışından canlı güncellenir.
class CreditBadge extends ConsumerWidget {
  const CreditBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credits = ref.watch(profileProvider).value?.credits ?? 0;
    return Tooltip(
      message: context.l10n.creditsGet,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => context.push('/paywall'),
        child: Container(
          // 44px min dokunma hedefi (WCAG/HIG); görsel yükseklik kompakt kalır.
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: FalcimColors.surfaceHigh,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: FalcimColors.goldDim),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CreditIcon(size: 15),
              const SizedBox(width: 6),
              Text(
                '$credits',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: FalcimColors.gold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fal türü seçim kartı (Standart / Premium) — kahve ve tarot akışlarında ortak.
class ReadingModeCard extends StatelessWidget {
  const ReadingModeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.disabledHint,
    required this.onTap,
    this.highlight = false,
  });

  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final bool highlight;
  final String disabledHint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = !enabled
        ? FalcimColors.surfaceHigh
        : selected
        ? FalcimColors.gold
        : FalcimColors.surfaceHigh;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: FalcimColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 26,
                color: highlight ? FalcimColors.gold : FalcimColors.lilac,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium,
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
                    Text(
                      enabled || disabledHint.isEmpty ? subtitle : disabledHint,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: FalcimColors.textDim,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: highlight
                      ? FalcimColors.gold
                      : FalcimColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: highlight
                        ? const Color(0xFF241A05)
                        : FalcimColors.text,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? FalcimColors.gold : FalcimColors.textDim,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Dekoratif üst banner — AI üretimi atmosferik görsel, altta zemine yumuşak
/// geçiş + ince altın çerçeve. Salt görsel (dekoratif) olduğu için semantic'ten
/// dışlanır. Paywall / onboarding / tarot giriş ekranlarında ortak kullanılır.
class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.asset, this.height = 150});

  final String asset;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: height,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: FalcimColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: FalcimColors.goldDim.withValues(alpha: 0.45),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              asset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            // Alt kenarı zemine yumuşakça bağla (metin/içerikle akıcı geçiş).
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    FalcimColors.bg.withValues(alpha: 0.5),
                  ],
                  stops: const [0.5, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Her fal ekranında görünen yasal ibare.
class EntertainmentDisclaimer extends StatelessWidget {
  const EntertainmentDisclaimer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        context.l10n.disclaimer,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
