import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// RevenueCat ve AdMob yapılandırması.
///
/// Anahtarlar `--dart-define` ile geçilir; tanımlı değilse özellikler zarifçe
/// devre dışı kalır (uygulama yine çalışır — paywall "yakında" durumu gösterir,
/// reklamlar Google'ın resmî TEST kimlikleriyle çalışır).
abstract final class MonetizationConfig {
  // ---- RevenueCat ----
  static const _rcApple = String.fromEnvironment('REVENUECAT_APPLE_KEY');
  static const _rcGoogle = String.fromEnvironment('REVENUECAT_GOOGLE_KEY');

  static String get revenueCatApiKey {
    if (kIsWeb) return '';
    return Platform.isIOS ? _rcApple : _rcGoogle;
  }

  static bool get purchasesEnabled => revenueCatApiKey.isNotEmpty;

  // ---- AdMob ----
  // Google'ın resmî test rewarded ad birim kimlikleri — hesap gerektirmez,
  // her zaman test reklamı döndürür. Yayında gerçek kimliklerle değişecek.
  static const _testRewardedIos = 'ca-app-pub-3940256099942544/1712485313';
  static const _testRewardedAndroid = 'ca-app-pub-3940256099942544/5224354917';

  static const _prodRewardedIos =
      String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const _prodRewardedAndroid =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');

  static String get rewardedAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isIOS) {
      return _prodRewardedIos.isNotEmpty ? _prodRewardedIos : _testRewardedIos;
    }
    return _prodRewardedAndroid.isNotEmpty
        ? _prodRewardedAndroid
        : _testRewardedAndroid;
  }
}

/// Kredi paketi — RevenueCat offering'indeki product_id ile eşleşir.
/// Kredi miktarı SUNUCUDA (revenuecat-webhook) belirlenir; buradaki değer
/// yalnızca UI gösterimi içindir.
class CreditPackage {
  const CreditPackage({
    required this.productId,
    required this.credits,
    required this.title,
    this.badge,
    this.popular = false,
  });

  final String productId;
  final int credits;
  final String title;
  final String? badge;
  final bool popular;
}

const creditPackages = [
  CreditPackage(
    productId: 'falcim_credits_3',
    credits: 3,
    title: '3 Fal',
  ),
  CreditPackage(
    productId: 'falcim_credits_10',
    credits: 10,
    title: '10 Fal',
    badge: '%20 avantajlı',
    popular: true,
  ),
  CreditPackage(
    productId: 'falcim_credits_25',
    credits: 25,
    title: '25 Fal',
    badge: '%35 avantajlı',
  ),
];
