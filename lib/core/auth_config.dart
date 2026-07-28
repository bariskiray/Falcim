import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Kimlik sağlayıcı yapılandırması.
///
/// `MonetizationConfig` ile aynı disiplin: anahtarlar `--dart-define` ile
/// geçilir, tanımlı değilse ilgili düğme GÖRÜNMEZ. Uygulama her hâlükârda
/// çalışır — e-posta kodu yapılandırma gerektirmeyen yedek yoldur.
///
/// App Store Yönergesi 4.8: uygulama üçüncü taraf sosyal giriş (Google)
/// sunuyorsa Sign in with Apple da EŞDEĞER bir seçenek olarak sunulmak
/// zorundadır. iOS'ta Apple girişi yapılandırma gerektirmediği (yetkilendirme
/// yeterli) için bu koşul kendiliğinden sağlanır.
abstract final class AuthConfig {
  // ---- Google ----
  /// iOS istemci kimliği (Google Cloud Console → Credentials → iOS).
  static const _googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  /// WEB istemci kimliği — Android'de de ZORUNLU. Supabase, gelen `id_token`'ın
  /// `aud` alanını bu kimliğe göre doğrular; eksikse giriş 400 ile reddedilir.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// google_sign_in `initialize(clientId:)` değeri — Android'de null (kimlik
  /// SHA-1 parmak iziyle eşlenir), iOS'ta açık verilir.
  static String? get googleClientId {
    if (kIsWeb) return googleWebClientId.isEmpty ? null : googleWebClientId;
    if (Platform.isIOS) {
      return _googleIosClientId.isEmpty ? null : _googleIosClientId;
    }
    return null;
  }

  static bool get googleEnabled {
    if (googleWebClientId.isEmpty) return false;
    if (kIsWeb) return true;
    // iOS'ta ayrıca iOS istemci kimliği şart; Android'de web kimliği yeter.
    return Platform.isIOS ? _googleIosClientId.isNotEmpty : Platform.isAndroid;
  }

  // ---- Apple ----
  /// Android/web'de Apple girişi Apple'ın web akışını kullanır: Services ID +
  /// dönüş adresi gerekir. iOS'ta ikisi de gerekmez (yerel yetkilendirme).
  static const appleServiceId = String.fromEnvironment('APPLE_SERVICE_ID');
  static const appleRedirectUri = String.fromEnvironment('APPLE_REDIRECT_URI');

  /// iOS'ta her zaman açık; diğer platformlarda web akışı yapılandırılmışsa.
  static bool get appleEnabled {
    if (!kIsWeb && Platform.isIOS) return true;
    return appleServiceId.isNotEmpty && appleRedirectUri.isNotEmpty;
  }
}
