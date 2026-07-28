import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../paywall/purchase_service.dart';

/// Açılış: anonim oturum açar, profil durumuna göre yönlendirir.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  String? _error;

  @override
  void initState() {
    super.initState();
    // Localizations gibi inherited widget'lara (context.l10n) initState
    // tamamlanmadan erişilemez; bootstrap'ı ilk kareden sonra çalıştır.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bootstrap();
    });
  }

  Future<void> _bootstrap() async {
    setState(() => _error = null);
    final l10n = context.l10n;
    final client = ref.read(supabaseProvider);
    try {
      if (client.auth.currentSession == null) {
        await client.auth.signInAnonymously();
      }
      // Satın almaları bu kullanıcıya bağla (webhook krediyi buradan eşler)
      await ref
          .read(purchaseServiceProvider)
          .configure(client.auth.currentUser!.id);
      final row = await client
          .from('profiles')
          .select()
          .eq('id', client.auth.currentUser!.id)
          .maybeSingle();

      if (!mounted) return;
      final onboarded =
          row != null && (row['display_name'] as String?)?.isNotEmpty == true;
      context.go(onboarded ? '/home' : '/onboarding');
    } on AuthException catch (e) {
      setState(() => _error = l10n.splashAuthError(e.message));
    } catch (_) {
      setState(() => _error = l10n.splashConnError);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Marka bloğu (logotip + slogan) — görselin alt yarısındaki sakin
    // karanlıkta, fincanın hemen altında durur.
    Widget brand = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Falcım',
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            color: FalcimColors.gold,
            letterSpacing: 3,
            shadows: [
              Shadow(
                color: FalcimColors.gold.withValues(alpha: 0.35),
                blurRadius: 24,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          context.l10n.splashTagline,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: FalcimColors.text),
        ),
      ],
    );
    // Tek seferlik yumuşak giriş; hareket kısıtlıysa doğrudan görünür.
    if (!context.reduceMotion) {
      brand = brand
          .animate()
          .fadeIn(duration: 700.ms, curve: Curves.easeOut)
          .slideY(begin: 0.16, end: 0, duration: 700.ms, curve: Curves.easeOut);
    }

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Tam ekran atmosferik zemin; yüklenemezse düz gece laciverti kalır.
          Image.asset(
            'assets/images/splash_bg.webp',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          // Alt yarıyı koyulaştıran scrim — logotip ve durum metni okunur kalsın.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  FalcimColors.bg.withValues(alpha: 0.0),
                  FalcimColors.bg.withValues(alpha: 0.18),
                  FalcimColors.bg.withValues(alpha: 0.90),
                ],
                // Fincan bölgesi aydınlık kalsın; koyulaşma metnin başladığı
                // alt bantta olsun.
                stops: const [0.0, 0.60, 0.80],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  // Görselin öznesi (ay + fincan + kartlar) üstte nefes alsın;
                  // marka bloğu onların ALTINDA kalsın, üstlerine binmesin.
                  const Spacer(flex: 5),
                  brand,
                  const SizedBox(height: 32),
                  if (_error == null)
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  else ...[
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _bootstrap,
                      child: Text(context.l10n.commonRetry),
                    ),
                  ],
                  const Spacer(flex: 1),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
