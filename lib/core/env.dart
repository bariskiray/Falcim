import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Ortam yapılandırması.
///
/// Üretimde `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
/// ile geçilir; tanımlanmamışsa lokal Supabase (`supabase start`) varsayılanları
/// kullanılır.
abstract final class Env {
  static const _definedUrl = String.fromEnvironment('SUPABASE_URL');
  static const _definedAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Android emülatörü host makineye 10.0.2.2 üzerinden erişir.
  static String get supabaseUrl {
    if (_definedUrl.isNotEmpty) return _definedUrl;
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:54321';
    return 'http://127.0.0.1:54321';
  }

  static String get supabaseAnonKey =>
      _definedAnonKey.isNotEmpty ? _definedAnonKey : _localAnonKey;

  /// `supabase start` çıktısındaki lokal publishable anahtar — tüm lokal
  /// kurulumlarda aynı olan paylaşımlı varsayılandır, gizli değildir.
  static const _localAnonKey =
      'sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH';
}
