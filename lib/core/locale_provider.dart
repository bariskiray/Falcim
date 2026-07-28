import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uygulamanın desteklediği diller (kod tarafı doğrulaması için).
const supportedAppLocales = <Locale>[Locale('tr'), Locale('en')];

bool _isSupported(String code) =>
    supportedAppLocales.any((l) => l.languageCode == code);

/// main() içinde gerçek örnekle override edilir; böylece ilk kare doğru dille
/// çizilir (senkron okuma).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider override edilmeli'),
);

const _localeKey = 'app_locale';

/// Seçili arayüz dili. Kullanıcı seçimi shared_preferences'ta kalıcıdır;
/// ilk açılışta cihaz diline (destekleniyorsa) yoksa Türkçe'ye düşer.
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getString(_localeKey);
    if (saved != null && _isSupported(saved)) return Locale(saved);

    final device = ui.PlatformDispatcher.instance.locale.languageCode;
    return _isSupported(device) ? Locale(device) : const Locale('tr');
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode;
    if (!_isSupported(code) || code == state.languageCode) return;
    state = Locale(code);
    await ref.read(sharedPreferencesProvider).setString(_localeKey, code);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
