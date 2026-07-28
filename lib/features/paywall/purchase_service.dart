import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../core/monetization_config.dart';

final purchaseServiceProvider = Provider<PurchaseService>(
  (ref) => PurchaseService(),
);

/// RevenueCat sarmalayıcı. Kredi yazımı SUNUCUDA (revenuecat-webhook) yapılır;
/// istemci yalnızca satın almayı başlatır.
class PurchaseService {
  bool _configured = false;
  String? _appUserId;

  /// Oturum açıldıktan sonra çağrılır — RevenueCat app user id'yi Supabase
  /// kullanıcı id'sine bağlar ki webhook krediyi doğru kullanıcıya yazsın.
  ///
  /// Kullanıcı DEĞİŞEBİLİR: yeni cihazda mevcut hesaba giriş yapmak `uid`'yi
  /// değiştirir. RevenueCat SDK'sı yalnız bir kez `configure` edilir, sonraki
  /// geçişler `logIn` ile yapılır. Bu ayrım atlanırsa SDK eski kimlikte kalır
  /// ve webhook krediyi ARTIK KULLANILMAYAN kullanıcıya yazar.
  Future<void> configure(String supabaseUserId) async {
    if (!MonetizationConfig.purchasesEnabled) return;
    try {
      if (_configured) {
        if (_appUserId != supabaseUserId) {
          await Purchases.logIn(supabaseUserId);
          _appUserId = supabaseUserId;
        }
        return;
      }
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
      await Purchases.configure(
        PurchasesConfiguration(MonetizationConfig.revenueCatApiKey)
          ..appUserID = supabaseUserId,
      );
      _configured = true;
      _appUserId = supabaseUserId;
    } catch (e) {
      debugPrint('RevenueCat configure hatası: $e');
    }
  }

  /// Hesap silindiğinde çağrılır — SDK anonim kimliğe döner, böylece aynı
  /// cihazdaki bir sonraki kullanıcı silinen hesabın kimliğini devralmaz.
  Future<void> logOut() async {
    if (!MonetizationConfig.purchasesEnabled || !_configured) return;
    try {
      await Purchases.logOut();
      _appUserId = null;
    } catch (e) {
      debugPrint('RevenueCat logOut hatası: $e');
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
        for (final p in current.availablePackages) p.storeProduct.identifier: p,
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

  /// Satın alımları geri yükler. Mağaza incelemesi "Geri Yükle" düğmesinin
  /// görünür GERİ BİLDİRİM vermesini bekler — sonuç çağırana döner.
  Future<RestoreOutcome> restore() async {
    if (!_configured) return RestoreOutcome.error;
    try {
      final info = await Purchases.restorePurchases();
      return info.entitlements.active.containsKey(kPremiumEntitlement)
          ? RestoreOutcome.restored
          : RestoreOutcome.nothingToRestore;
    } catch (e) {
      debugPrint('restore hatası: $e');
      return RestoreOutcome.error;
    }
  }
}

enum BuyOutcome { success, cancelled, error }

enum RestoreOutcome { restored, nothingToRestore, error }

/// Aktif "premium" aboneliği var mı? RevenueCat entitlement'i canlı izlenir —
/// satın alma, yenileme ve iptal anında güncellenir. Satın alma kapalıysa daima
/// false döner (özellik zarifçe devre dışı).
final premiumProvider = StreamProvider<bool>((ref) {
  if (!MonetizationConfig.purchasesEnabled) {
    return Stream<bool>.value(false);
  }

  bool hasPremium(CustomerInfo info) =>
      info.entitlements.active.containsKey(kPremiumEntitlement);

  final controller = StreamController<bool>();
  void listener(CustomerInfo info) {
    if (!controller.isClosed) controller.add(hasPremium(info));
  }

  // İlk değeri çek; sonra canlı güncellemeleri dinle.
  unawaited(() async {
    try {
      final info = await Purchases.getCustomerInfo();
      if (!controller.isClosed) controller.add(hasPremium(info));
    } catch (_) {
      if (!controller.isClosed) controller.add(false);
    }
  }());
  Purchases.addCustomerInfoUpdateListener(listener);

  ref.onDispose(() {
    Purchases.removeCustomerInfoUpdateListener(listener);
    controller.close();
  });

  return controller.stream;
});
