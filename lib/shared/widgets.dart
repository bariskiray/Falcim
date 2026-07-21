import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/falci.dart';
import '../core/providers.dart';
import '../core/theme.dart';

/// Görsel varlıklar gelene dek gradyan daire + emoji falcı avatarı.
class FalciAvatar extends StatelessWidget {
  const FalciAvatar({super.key, required this.falci, this.size = 96});

  final Falci falci;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: falci.id == 'zuhal'
              ? const [Color(0xFF3B2E5A), Color(0xFF1E1A38)]
              : const [Color(0xFF5A4020), Color(0xFF2E2314)],
        ),
        border: Border.all(color: FalcimColors.gold, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(falci.emoji, style: TextStyle(fontSize: size * 0.45)),
    );
  }
}

/// Kredi bakiyesi rozeti — profil akışından canlı güncellenir.
class CreditBadge extends ConsumerWidget {
  const CreditBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credits =
        ref.watch(profileProvider).value?.credits ?? 0;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/paywall'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: FalcimColors.surfaceHigh,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: FalcimColors.goldDim),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🪙', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text('$credits',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: FalcimColors.gold)),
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
        'Falcım eğlence amaçlıdır; içerikler gerçek yaşam kararlarınız için '
        'tavsiye niteliği taşımaz.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
