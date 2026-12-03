import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../constant/app_constant.dart';
import '../data/models/subscription_offer_info.dart';
import 'ad_service/ad_services.dart';

/// RevenueCat billing layer.
///
/// Product / package IDs come from Remote Config `plan_id` and must match
/// RevenueCat / store identifiers (you will add those keys later).
class RevenueCatService {
  RevenueCatService._();

  static bool _configured = false;
  static final RxMap<String, Package> packagesByPlanId = <String, Package>{}.obs;
  static final RxBool isPremium = false.obs;
  static final RxBool isReady = false.obs;

  static bool get isConfigured => _configured;

  static Future<void> init() async {
    if (_configured) return;

    final apiKey = GetPlatform.isIOS
        ? AppConstant.revenueCatIosApiKey.trim()
        : AppConstant.revenueCatAndroidApiKey.trim();

    if (apiKey.isEmpty) {
      if (kDebugMode) {
        debugPrint(
          '💎 [RevenueCat] API key empty — configure later. '
          'Paywall will use RC display_price fallbacks.',
        );
      }
      isReady.value = true;
      return;
    }

    try {
      final config = PurchasesConfiguration(apiKey);
      await Purchases.configure(config);
      if (kDebugMode) {
        await Purchases.setLogLevel(LogLevel.debug);
      }
      _configured = true;
      await refreshCustomerInfo();
      await refreshOfferings();
      isReady.value = true;
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] configured');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] init failed: $e');
      }
      isReady.value = true;
    }
  }

  static Future<void> refreshOfferings() async {
    if (!_configured) return;
    try {
      final offerings = await Purchases.getOfferings();
      final map = <String, Package>{};

      void indexPackage(Package package) {
        final productId = package.storeProduct.identifier.trim();
        final packageId = package.identifier.trim();
        if (productId.isNotEmpty) map[productId] = package;
        if (packageId.isNotEmpty) map[packageId] = package;
        // Also index bare plan aliases like yearly/monthly if present in id.
        final lower = productId.toLowerCase();
        for (final alias in ['yearly', 'monthly', 'weekly', 'lifetime']) {
          if (lower.contains(alias)) {
            map.putIfAbsent(alias, () => package);
          }
        }
      }

      final current = offerings.current;
      if (current != null) {
        for (final p in current.availablePackages) {
          indexPackage(p);
        }
      }
      for (final offering in offerings.all.values) {
        for (final p in offering.availablePackages) {
          indexPackage(p);
        }
      }

      packagesByPlanId.assignAll(map);
      if (kDebugMode) {
        debugPrint(
          '💎 [RevenueCat] packages indexed: ${map.keys.join(', ')}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] offerings error: $e');
      }
    }
  }

  static Future<void> refreshCustomerInfo() async {
    if (!_configured) return;
    try {
      final info = await Purchases.getCustomerInfo();
      _applyCustomerInfo(info);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] customerInfo error: $e');
      }
    }
  }

  static void _applyCustomerInfo(CustomerInfo info) {
    final active = info.entitlements.active.isNotEmpty;
    isPremium.value = active;
    ADService.isPremiumRx.value = active;
  }

  static Package? packageForPlan(String planId) {
    final id = planId.trim();
    if (id.isEmpty) return null;
    return packagesByPlanId[id] ??
        packagesByPlanId[id.toLowerCase()];
  }

  static StoreProduct? productForPlan(String planId) {
    return packageForPlan(planId)?.storeProduct;
  }

  /// Trial / intro / regular offer details for UI text resolution.
  static SubscriptionOfferInfo offerInfoForPlan(String planId) {
    final product = productForPlan(planId);
    if (product == null) return SubscriptionOfferInfo.empty;

    final price = product.priceString.trim();
    final intro = product.introductoryPrice;

    if (intro != null) {
      final introPrice = intro.priceString.trim();
      final isFreeTrial = intro.price == 0;

      if (isFreeTrial) {
        final trialDays = _periodToDays(intro.periodUnit, intro.periodNumberOfUnits);
        final trialText = _formatTrialText(intro.periodUnit, intro.periodNumberOfUnits);
        return SubscriptionOfferInfo(
          kind: SubscriptionOfferKind.trial,
          price: price,
          introPrice: introPrice,
          trialText: trialText,
          trialDays: trialDays > 0 ? '$trialDays' : '',
        );
      }

      // Paid introductory offer.
      if (introPrice.isNotEmpty && introPrice != price) {
        return SubscriptionOfferInfo(
          kind: SubscriptionOfferKind.intro,
          price: price,
          introPrice: introPrice,
        );
      }
    }

    return SubscriptionOfferInfo(
      kind: SubscriptionOfferKind.none,
      price: price,
    );
  }

  static int _periodToDays(PeriodUnit unit, int count) {
    switch (unit) {
      case PeriodUnit.day:
        return count;
      case PeriodUnit.week:
        return count * 7;
      case PeriodUnit.month:
        return count * 30;
      case PeriodUnit.year:
        return count * 365;
      case PeriodUnit.unknown:
        return 0;
    }
  }

  static String _formatTrialText(PeriodUnit unit, int count) {
    if (count <= 0) return 'Free Trial';
    switch (unit) {
      case PeriodUnit.day:
        return count == 1 ? '1-Day Free Trial' : '$count-Day Free Trial';
      case PeriodUnit.week:
        final days = count * 7;
        return days == 1 ? '1-Day Free Trial' : '$days-Day Free Trial';
      case PeriodUnit.month:
        return count == 1 ? '1-Month Free Trial' : '$count-Month Free Trial';
      case PeriodUnit.year:
        return count == 1 ? '1-Year Free Trial' : '$count-Year Free Trial';
      case PeriodUnit.unknown:
        return 'Free Trial';
    }
  }

  static Future<bool> purchasePlan(String planId) async {
    final package = packageForPlan(planId);
    if (!_configured || package == null) {
      if (kDebugMode) {
        debugPrint(
          '💎 [RevenueCat] purchase skipped — not configured or '
          'package missing for planId=$planId',
        );
      }
      return false;
    }
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _applyCustomerInfo(result.customerInfo);
      return isPremium.value;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] purchase error: $code');
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] purchase error: $e');
      }
      return false;
    }
  }

  static Future<bool> restorePurchases() async {
    if (!_configured) return false;
    try {
      final info = await Purchases.restorePurchases();
      _applyCustomerInfo(info);
      return isPremium.value;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] restore error: $e');
      }
      return false;
    }
  }
}
