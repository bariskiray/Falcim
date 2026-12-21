import 'package:go_router/go_router.dart';

import '../features/auth/account_screen.dart';
import '../features/capture/capture_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/paywall/paywall_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reading/reading_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/tarot/tarot_draw_screen.dart';
import '../features/tarot/tarot_intro_screen.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
    GoRoute(
      path: '/capture',
      builder: (_, state) =>
          CaptureScreen(falciId: state.uri.queryParameters['falci'] ?? 'esma'),
    ),
    GoRoute(
      path: '/tarot',
      builder: (_, state) => TarotIntroScreen(
        falciId: state.uri.queryParameters['falci'] ?? 'esma',
      ),
    ),
    GoRoute(
      path: '/tarot/draw',
      builder: (_, state) {
        final args = state.extra as TarotDrawArgs?;
        // Argümansız erişimde (deep link / yenileme) açılım seçimine dön.
        if (args == null) return const TarotIntroScreen(falciId: 'esma');
        return TarotDrawScreen(args: args);
      },
    ),
    GoRoute(
      path: '/reading/:id',
      builder: (_, state) =>
          ReadingScreen(fortuneId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
    GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
    // Varsayılan: hesabı kimliğe bağla. Kimlik zaten kayıtlıysa akış
    // kendiliğinden girişe döner — ayrı bir "giriş" rotası YOKTUR.
    // ?mode=manage → kayıtlı hesabın giriş yöntemlerini yönet
    GoRoute(
      path: '/account',
      builder: (_, state) => AccountScreen(
        mode: state.uri.queryParameters['mode'] == 'manage'
            ? AccountMode.manage
            : AccountMode.connect,
      ),
    ),
    GoRoute(path: '/paywall', builder: (_, _) => const PaywallScreen()),
  ],
);
