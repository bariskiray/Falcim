import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() => _error = null);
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
      final onboarded = row != null &&
          (row['display_name'] as String?)?.isNotEmpty == true;
      context.go(onboarded ? '/home' : '/onboarding');
    } on AuthException catch (e) {
      setState(() => _error = 'Bağlantı kurulamadı: ${e.message}');
    } catch (_) {
      setState(() => _error = 'Bağlantı kurulamadı. İnternetini kontrol et.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('☕', style: const TextStyle(fontSize: 64))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                  begin: const Offset(0.94, 0.94),
                  end: const Offset(1.06, 1.06),
                  duration: 1200.ms,
                  curve: Curves.easeInOut,
                ),
            const SizedBox(height: 16),
            Text('Falcım',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: FalcimColors.gold,
                      letterSpacing: 2,
                    )),
            const SizedBox(height: 8),
            Text('Fincanın dile gelsin',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: FalcimColors.textDim,
                    )),
            const SizedBox(height: 40),
            if (_error == null)
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _bootstrap,
                child: const Text('Tekrar dene'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
