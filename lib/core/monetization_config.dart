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

  static const _prodRewardedIos = String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const _prodRewardedAndroid = String.fromEnvironment(
    'ADMOB_REWARDED_ANDROID',
  );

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

/// Mağaza incelemesi için ZORUNLU yasal bağlantılar.
///
/// App Store Yönergesi 3.1.2: abonelik satılan ekranda Kullanım Koşulları
/// (EULA) ve Gizlilik Politikası bağlantıları BULUNMAK ZORUNDA. Eksikse
/// gönderim reddedilir. `--dart-define` ile geçilir; boşsa bağlantı satırı
/// gizlenir (debug'da uyarı basılır) — yayın öncesi mutlaka doldurulmalı.
abstract final class LegalConfig {
  static const termsUrl = String.fromEnvironment('TERMS_URL');
  static const privacyUrl = String.fromEnvironment('PRIVACY_URL');

  static bool get isConfigured => termsUrl.isNotEmpty && privacyUrl.isNotEmpty;
}

/// Kredi paketi — RevenueCat offering'indeki product_id ile eşleşir.
///
/// Kredi miktarı SUNUCUDA (revenuecat-webhook · CREDIT_MAP) belirlenir;
/// buradaki değer yalnızca UI gösterimi içindir — ikisini senkron tut.
///
/// FİYAT BURADA TUTULMAZ: App Store Connect / Play Console'da tanımlanır,
/// RevenueCat üzerinden `storeProduct.priceString` ile okunur. Böylece her
/// ülkede yerel fiyat ve yerel para birimi doğru görünür. Birim fiyat ve
/// "avantaj" yüzdesi de bu canlı fiyatlardan hesaplanır (bkz. paywall_screen),
/// hardcode edilmez — aksi halde TL yerelleştirmesinde yanlış yüzde gösterilir.
class CreditPackage {
  const CreditPackage({
    required this.productId,
    required this.credits,
    this.popular = false,
  });

  final String productId;
  final int credits;
  final bool popular;
}

/// Birim fiyat çıpası: "%N avantajlı" rozeti bu paketin kredi başına
/// fiyatına göre hesaplanır.
const kAnchorPackId = 'falcim_credits_1';

/// Kredi paketleri.
///
/// Birim maliyet (ölçüldü): premium sesli fal ≈ $0.48 ortalama
/// (taban $0.38 · 3 soruyla tavan $0.59). Mağaza komisyonu %15 (Small
/// Business) ile %30 arasında. Kural: kredi, komisyon SONRASI maliyetin en az
/// 2× üstünde satılmalı — %30 komisyonda bile pozitif marj kalsın.
///
/// Önerilen ABD fiyatları ve %30 komisyondaki marj:
///   1  →  $1.99  ($1.99/kredi)  marj ~%65
///   3  →  $4.99  ($1.66/kredi)  marj ~%59
///   10 →  $14.99 ($1.50/kredi)  marj ~%54   ← en popüler
///   25 →  $34.99 ($1.40/kredi)  marj ~%51
///
/// NOT: 25'li paket önceden $29.99 ($1.20/kredi) idi — %30 komisyon + yoğun
/// soru kullanımında marj ~%30'a düşüyordu. $34.99 bu riski kapatır.
const creditPackages = [
  // 1 kredi çıpası: hem düşük taahhütlü giriş hem de paket iskontolarının
  // dürüstçe kıyaslandığı referans birim fiyat.
  CreditPackage(productId: kAnchorPackId, credits: 1),
  CreditPackage(productId: 'falcim_credits_3', credits: 3),
  CreditPackage(productId: 'falcim_credits_10', credits: 10, popular: true),
  CreditPackage(productId: 'falcim_credits_25', credits: 25),
];

/// RevenueCat "premium" entitlement kimliği. Aktif abonelik istemcide bu
/// entitlement üzerinden okunur (reklamsızlık, Premium rozeti). Kredi ise
/// sunucuda (revenuecat-webhook) dönemlik verilir.
const kPremiumEntitlement = 'premium';

/// Abonelik planı — RevenueCat offering'indeki product_id ile eşleşir.
/// [creditsPerPeriod] yalnızca UI gösterimi içindir; gerçek grant SUNUCUDA
/// (revenuecat-webhook · SUBSCRIPTION_CREDITS) yapılır — ikisini senkron tut.
class SubscriptionPlan {
  const SubscriptionPlan({
    required this.productId,
    required this.creditsPerPeriod,
    required this.period,
    this.bestValue = false,
  });

  final String productId;
  final int creditsPerPeriod;

  /// 'week' | 'month' — UI'da "Haftada/Ayda N kredi" metnini seçer.
  final String period;
  final bool bestValue;

  /// Aylık planın haftalık planla kıyaslanabilmesi için dönem uzunluğu.
  double get weeksPerPeriod => period == 'week' ? 1 : 4.345;
}

/// Abonelik planları.
///
/// Tasarım kuralı: abonelik, en iyi paketten daha iyi birim fiyat vermeli ama
/// SINIRSIZ SESLİ FAL ASLA verilmemeli — günde 3 fal çeken bir kullanıcı
/// ~$43/ay COGS üretir. Değer, kredi hacminden çok ayrıcalıklardan gelir
/// (reklamsız + Premium rozeti + otomatik yüklenen kredi).
///
/// Önerilen ABD fiyatları ve %30 komisyondaki marj:
///   Haftalık → $4.99  (3 kredi/hafta · $1.66/kredi)  marj ~%59
///   Aylık    → $16.99 (12 kredi/ay  · $1.42/kredi)  marj ~%47   ← en avantajlı
///
/// Aylık, haftalığın aylık karşılığından (~$21.6) %21 ucuz: yükseltme için
/// yeterli teşvik, marjı bozmayacak kadar ölçülü.
///
/// YILLIK PLAN BİLİNÇLİ OLARAK YOK: 12 aylık kredi hacminin COGS'u, kabul
/// edilebilir herhangi bir yıllık fiyatı aşıyor (ör. $99.99'a 200 kredi =
/// zararına satış) ve iade riski çok büyük.
///
/// Ücretsiz deneme mağazada tanımlanabilir; sunucu deneme döneminde tam
/// dönem kredisi yerine yalnız 1 kredi verir (bkz. webhook · TRIAL_CREDITS).
const subscriptionPlans = [
  SubscriptionPlan(
    productId: 'falcim_premium_weekly',
    creditsPerPeriod: 3,
    period: 'week',
  ),
  SubscriptionPlan(
    productId: 'falcim_premium_monthly',
    creditsPerPeriod: 12,
    period: 'month',
    bestValue: true,
  ),
];
