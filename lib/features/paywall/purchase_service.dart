import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/monetization_config.dart';

final purchaseServiceProvider =
    Provider<PurchaseService>((ref) => PurchaseService());

/// RevenueCat sarmalayıcı. Kredi yazımı SUNUCUDA (revenuecat-webhook) yapılır;
/// istemci yalnızca satın almayı başlatır.
class PurchaseService {
  bool _configured = false;

  /// Oturum açıldıktan sonra çağrılır — RevenueCat app user id'yi Supabase
  /// kullanıcı id'sine bağlar ki webhook krediyi doğru kullanıcıya yazsın.
  Future<void> configure(String supabaseUserId) async {
    if (!MonetizationConfig.purchasesEnabled || _configured) return;
    try {
      await Purchases.setLogLevel(
        kDebugMode ? LogLevel.debug : LogLevel.error,
      );
      await Purchases.configure(
        PurchasesConfiguration(MonetizationConfig.revenueCatApiKey)
          ..appUserID = supabaseUserId,
      );
      _configured = true;
    } catch (e) {
      debugPrint('RevenueCat configure hatası: $e');
    }
  }

  /// Mevcut offering'deki paketleri product_id → Package eşlemesiyle döner.
  Future<Map<String, Package>> loadPackages() async {
    if (!_configured) return {};
    try {
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) return {};
      return {
        for (final p in current.availablePackages)
          p.storeProduct.identifier: p,
      };
    } catch (e) {
      debugPrint('offerings yükleme hatası: $e');
      return {};
    }
  }

  /// Satın almayı başlatır. Başarılıysa success — ama kredi webhook ile gelir,
  /// istemci bakiyeyi Realtime'dan görür.
  Future<BuyOutcome> purchase(Package package) async {
    try {
      await Purchases.purchase(PurchaseParams.package(package));
      return BuyOutcome.success;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return BuyOutcome.cancelled;
      }
      debugPrint('satın alma hatası: $code');
      return BuyOutcome.error;
    } catch (e) {
      debugPrint('satın alma hatası: $e');
      return BuyOutcome.error;
    }
  }

  Future<void> restore() async {
    if (!_configured) return;
    try {
      await Purchases.restorePurchases();
    } catch (e) {
      debugPrint('restore hatası: $e');
    }
  }
}

enum BuyOutcome { success, cancelled, error }
