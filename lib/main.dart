import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'shared/rewarded_ad_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabaseAnonKey,
  );

  // AdMob SDK'yı arka planda başlat (ilk reklamın hızlı gelmesi için)
  unawaited(RewardedAdService.ensureInitialized());

  runApp(const ProviderScope(child: FalcimApp()));
}
