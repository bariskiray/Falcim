import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/capture/capture_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/reading/reading_screen.dart';
import '../features/splash/splash_screen.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
    GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
    GoRoute(
      path: '/capture',
      builder: (_, state) => CaptureScreen(
        falciId: state.uri.queryParameters['falci'] ?? 'esma',
      ),
    ),
    GoRoute(
      path: '/reading/:id',
      builder: (_, state) =>
          ReadingScreen(fortuneId: state.pathParameters['id']!),
    ),
    GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
    GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
    // Faz 6'da doldurulacak
    GoRoute(
      path: '/paywall',
      builder: (_, _) => const _PlaceholderScreen(title: 'Kredi Al'),
    ),
  ],
);

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text('$title — yakında',
            style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}
