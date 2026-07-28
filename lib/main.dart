import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'core/locale_provider.dart';
import 'shared/rewarded_ad_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );

  // Dil tercihini senkron okuyabilmek için önceden yükle (ilk kare doğru dille).
  final prefs = await SharedPreferences.getInstance();

  // AdMob SDK'yı arka planda başlat (ilk reklamın hızlı gelmesi için)
  unawaited(RewardedAdService.ensureInitialized());

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const FalcimApp(),
    ),
  );
}
