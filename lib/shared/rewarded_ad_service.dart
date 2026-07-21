import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/monetization_config.dart';

/// AdMob rewarded reklam sarmalayıcı.
///
/// Kredi, reklam izlenince istemcide DEĞİL, AdMob'un sunucu tarafı doğrulama
/// (SSV) callback'i `admob-ssv` fonksiyonunu çağırınca yazılır. Böylece reklam
/// gerçekten izlenmeden kredi verilmez.
class RewardedAdService {
  RewardedAd? _ad;
  bool _loading = false;
  static bool _sdkReady = false;

  static Future<void> ensureInitialized() async {
    if (_sdkReady || kIsWeb) return;
    await MobileAds.instance.initialize();
    _sdkReady = true;
  }

  Future<void> load() async {
    if (kIsWeb || _loading || _ad != null) return;
    _loading = true;
    await ensureInitialized();
    await RewardedAd.load(
      adUnitId: MonetizationConfig.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _loading = false;
        },
        onAdFailedToLoad: (err) {
          debugPrint('rewarded yüklenemedi: $err');
          _ad = null;
          _loading = false;
        },
      ),
    );
  }

  bool get isReady => _ad != null;

  /// Reklamı gösterir. [userId] SSV callback'ine `custom_data` olarak geçer;
  /// admob-ssv bu id'ye +1 kredi yazar. Kullanıcı ödülü hak ederse [onEarned]
  /// tetiklenir (yalnız UI geri bildirimi için — kredi sunucuda verilir).
  Future<bool> show({
    required String userId,
    required VoidCallback onEarned,
  }) async {
    final ad = _ad;
    if (ad == null) return false;
    _ad = null;

    await ad.setServerSideOptions(
      ServerSideVerificationOptions(userId: userId),
    );
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        load(); // sonraki için ön-yükle
      },
      onAdFailedToShowFullScreenContent: (ad, err) {
        ad.dispose();
        load();
      },
    );

    var earned = false;
    await ad.show(
      onUserEarnedReward: (_, _) {
        earned = true;
        onEarned();
      },
    );
    return earned;
  }

  void dispose() {
    _ad?.dispose();
    _ad = null;
  }
}
