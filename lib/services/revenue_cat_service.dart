import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../constant/app_constant.dart';
import '../data/models/subscription_offer_info.dart';
import '../controllers/home/home_controller.dart';
import 'ad_service/ad_services.dart';
import 'api_service.dart';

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

  /// Buys [planId] and reports exactly what happened (for analytics + UI).
  static Future<PurchaseOutcome> purchasePlan(String planId) async {
    if (!_configured) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] purchase skipped — not configured');
      }
      return const PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'not_configured',
      );
    }
    final package = packageForPlan(planId);
    if (package == null) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] purchase skipped — no package for $planId');
      }
      return const PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'product_not_found',
      );
    }
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _applyCustomerInfo(result.customerInfo);
      final tx = result.storeTransaction;
      // The store completed the payment → tell our backend (credits /
      // subscription). Runs in the background; never blocks the paywall.
      unawaited(
        syncPurchaseWithBackend(
          productId: tx.productIdentifier.isNotEmpty
              ? tx.productIdentifier
              : package.storeProduct.identifier,
          transactionId: tx.transactionIdentifier,
        ),
      );
      if (!isPremium.value) {
        // Store charged but no active entitlement in RevenueCat.
        return PurchaseOutcome(
          PurchaseStatus.failed,
          reason: 'entitlement_not_active',
          transactionId: tx.transactionIdentifier,
        );
      }
      return PurchaseOutcome(
        PurchaseStatus.success,
        transactionId: tx.transactionIdentifier,
      );
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] purchase error: $code');
      }
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        return const PurchaseOutcome(
          PurchaseStatus.cancelled,
          reason: 'user_cancelled',
        );
      }
      return PurchaseOutcome(
        PurchaseStatus.failed,
        reason: code == PurchasesErrorCode.paymentPendingError
            ? 'payment_pending'
            : code.name,
        errorMessage: e.message,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] purchase error: $e');
      }
      return PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'exception',
        errorMessage: e.runtimeType.toString(),
      );
    }
  }

  /// POST `purchases/sync` with the store product id and transaction id
  /// (Bearer token added by [ApiService]). Retries up to 3 times on network /
  /// server errors, then refreshes the user's credits on success.
  static Future<bool> syncPurchaseWithBackend({
    required String productId,
    required String transactionId,
  }) async {
    // Android subscriptions come as "productId:basePlanId" → keep productId.
    final cleanProductId = productId.split(':').first.trim();
    final cleanTxId = transactionId.trim();
    if (cleanProductId.isEmpty || cleanTxId.isEmpty) {
      if (kDebugMode) {
        debugPrint(
          '💎 [PurchaseSync] skipped — productId="$cleanProductId" '
          'transactionId="$cleanTxId"',
        );
      }
      return false;
    }

    const maxAttempts = 3;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      final response = await ApiService.post(
        url: '${baseUrl}purchases/sync',
        body: {'productId': cleanProductId, 'transactionId': cleanTxId},
      );
      final code = response?.statusCode;
      if (code == 200 || code == 201) {
        if (kDebugMode) {
          debugPrint('💎 [PurchaseSync] synced $cleanProductId ($cleanTxId)');
        }
        if (Get.isRegistered<HomeController>()) {
          unawaited(Get.find<HomeController>().fetchCredits());
        }
        return true;
      }
      // 4xx (other than 408 / 429) will not change on retry.
      final retryable =
          code == null || code >= 500 || code == 408 || code == 429;
      if (!retryable || attempt == maxAttempts) break;
      await Future.delayed(Duration(seconds: 2 * attempt));
    }
    if (kDebugMode) {
      debugPrint('💎 [PurchaseSync] failed for $cleanProductId ($cleanTxId)');
    }
    return false;
  }

  /// Restores purchases. Success only when an entitlement is active after it.
  static Future<PurchaseOutcome> restorePurchases() async {
    if (!_configured) {
      return const PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'not_configured',
      );
    }
    try {
      final info = await Purchases.restorePurchases();
      _applyCustomerInfo(info);
      return isPremium.value
          ? const PurchaseOutcome(PurchaseStatus.success)
          : const PurchaseOutcome(
              PurchaseStatus.failed,
              reason: 'nothing_to_restore',
            );
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] restore error: $e');
      }
      return PurchaseOutcome(
        PurchaseStatus.failed,
        reason: PurchasesErrorHelper.getErrorCode(e).name,
        errorMessage: e.message,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] restore error: $e');
      }
      return PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'exception',
        errorMessage: e.runtimeType.toString(),
      );
    }
  }
}

enum PurchaseStatus { success, cancelled, failed }

/// Result of [RevenueCatService.purchasePlan] / [RevenueCatService.restorePurchases].
class PurchaseOutcome {
  final PurchaseStatus status;

  /// Short machine reason: `user_cancelled`, `payment_pending`,
  /// `product_not_found`, `not_configured`, `entitlement_not_active`,
  /// `nothing_to_restore`, `exception`, or a RevenueCat error code name.
  final String reason;
  final String? errorMessage;
  final String? transactionId;

  const PurchaseOutcome(
    this.status, {
    this.reason = '',
    this.errorMessage,
    this.transactionId,
  });

  bool get isSuccess => status == PurchaseStatus.success;
}
