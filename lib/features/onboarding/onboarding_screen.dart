import 'package:flutter/material.dart';

/// Faz 3'te doldurulacak — isim, doğum tarihi, ilişki durumu, onaylar.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Onboarding — Faz 3')),
    );
  }
}
