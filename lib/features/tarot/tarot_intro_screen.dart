import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/repositories.dart';
import '../../core/tarot_deck.dart';
import '../../core/theme.dart';
import '../../shared/widgets.dart';
import 'tarot_draw_screen.dart';

/// Tarot açılım seçimi + niyet + fal türü (standart/premium). Buradan kart
/// çekme ritüeline geçilir.
class TarotIntroScreen extends ConsumerStatefulWidget {
  const TarotIntroScreen({super.key, required this.falciId});

  final String falciId;

  @override
  ConsumerState<TarotIntroScreen> createState() => _TarotIntroScreenState();
}

class _TarotIntroScreenState extends ConsumerState<TarotIntroScreen> {
  TarotSpread _spread = TarotSpread.threeCard;
  final _intention = TextEditingController();
  bool _premium = false;

  @override
  void dispose() {
    _intention.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final profile = ref.watch(profileProvider).value;
    final credits = profile?.credits ?? 0;
    final falci = ref
        .watch(falcilarProvider)
        .value
        ?.where((f) => f.id == widget.falciId)
        .firstOrNull;

    // Ücretsiz standart hak (kahve falıyla paylaşılır): günlük hak ya da
    // reklamla kazanılmış bonus.
    final canUseStandard = profile?.hasFreeStandardFal ?? true;
    final effectivePremium = _premium || !canUseStandard;
    // Premium seçili ama kredi yok → kart ritüeline hiç girme, paywall'a git.
    final needsPurchase = effectivePremium && credits < 1;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.tarotIntroTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Tarot görseli + falcı başlığı tek işlevsel blokta: görsel zemin,
            // altta scrim üzerinde "X senin için kartları açacak".
            Container(
              height: 150,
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
                    'assets/images/hero_tarot.webp',
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          FalcimColors.bg.withValues(alpha: 0.10),
                          FalcimColors.bg.withValues(alpha: 0.60),
                          FalcimColors.bg.withValues(alpha: 0.94),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                  if (falci != null)
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              FalciAvatar(falci: falci, size: 48, glow: false),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      falci.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleLarge,
                                    ),
                                    Text(
                                      l10n.tarotFalciWillRead,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: FalcimColors.text),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ---- Açılım seçimi ----
            Text(
              l10n.tarotChooseSpread,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            _SpreadOption(
              icon: Icons.today_outlined,
              title: l10n.tarotSpreadSingle,
              subtitle: l10n.tarotSpreadSingleSub,
              count: 1,
              selected: _spread == TarotSpread.single,
              onTap: () => setState(() => _spread = TarotSpread.single),
            ),
            const SizedBox(height: 10),
            _SpreadOption(
              icon: Icons.view_column_outlined,
              title: l10n.tarotSpreadThree,
              subtitle: l10n.tarotSpreadThreeSub,
              count: 3,
              selected: _spread == TarotSpread.threeCard,
              onTap: () => setState(() => _spread = TarotSpread.threeCard),
            ),
            const SizedBox(height: 10),
            _SpreadOption(
              icon: Icons.favorite_border,
              title: l10n.tarotSpreadLove,
              subtitle: l10n.tarotSpreadLoveSub,
              count: 3,
              selected: _spread == TarotSpread.love,
              onTap: () => setState(() => _spread = TarotSpread.love),
            ),

            const SizedBox(height: 24),

            // ---- Niyet ----
            Text(
              l10n.tarotIntentionLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _intention,
              maxLines: 2,
              maxLength: 160,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(hintText: l10n.tarotIntentionHint),
            ),

            const SizedBox(height: 8),

            // ---- Fal türü ----
            Text(
              l10n.capChooseType,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            ReadingModeCard(
              title: l10n.capStandardTitle,
              subtitle: l10n.capStandardSubtitle,
              badge: l10n.capBadgeFree,
              icon: Icons.article_outlined,
              selected: !effectivePremium,
              enabled: canUseStandard,
              disabledHint: l10n.capDailyUsedHint,
              onTap: canUseStandard
                  ? () => setState(() => _premium = false)
                  : null,
            ),
            const SizedBox(height: 10),
            ReadingModeCard(
              title: l10n.capPremiumTitle,
              subtitle: l10n.capPremiumSubtitle,
              badge: l10n.capBadge1Credit,
              icon: Icons.graphic_eq,
              selected: effectivePremium,
              enabled: true,
              highlight: true,
              disabledHint: '',
              onTap: () => setState(() => _premium = true),
            ),
            if (effectivePremium && credits < 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 16,
                      color: FalcimColors.gold,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.capNoCreditHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 20),
            // Kredisiz premium açılım BAŞLATILMAZ: kullanıcı kartları çekip
            // ritüeli tamamladıktan sonra sunucudan "kredin yok" almasın.
            FilledButton.icon(
              onPressed: () {
                HapticFeedback.mediumImpact();
                if (needsPurchase) {
                  context.push('/paywall');
                  return;
                }
                context.push(
                  '/tarot/draw',
                  extra: TarotDrawArgs(
                    falciId: widget.falciId,
                    spread: _spread,
                    premium: effectivePremium,
                    intention: _intention.text,
                  ),
                );
              },
              icon: Icon(
                needsPurchase ? Icons.auto_awesome : Icons.shuffle_rounded,
                size: 20,
              ),
              label: Text(
                needsPurchase ? l10n.creditsGet : l10n.tarotStartDraw,
              ),
            ),
            const SizedBox(height: 8),
            const EntertainmentDisclaimer(),
          ],
        ),
      ),
    );
  }
}

class _SpreadOption extends StatelessWidget {
  const _SpreadOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: FalcimColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? FalcimColors.gold : FalcimColors.surfaceHigh,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 26,
              color: selected ? FalcimColors.gold : FalcimColors.lilac,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: FalcimColors.textDim,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: FalcimColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                l10n.tarotCardCount(count),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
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
    );
  }
}
