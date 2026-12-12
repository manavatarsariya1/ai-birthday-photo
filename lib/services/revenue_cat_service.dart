import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../constant/app_constant.dart';
import '../data/models/subscription_offer_info.dart';
import '../controllers/home/home_controller.dart';
import 'ad_service/ad_services.dart';
import 'api_service.dart';
import 'log_event_manager.dart';
import '../utils/pref_service.dart';

/// RevenueCat billing layer.
///
/// Product / package IDs come from Remote Config `plan_id` and must match
/// RevenueCat / store identifiers (you will add those keys later).
class RevenueCatService {
  RevenueCatService._();

  static bool _configured = false;
  static final RxMap<String, Package> packagesByPlanId =
      <String, Package>{}.obs;
  static final RxBool isPremium = false.obs;

  /// Consumable coin packs fetched by product id (they may not be in any
  /// RevenueCat offering). Used by the coin paywall.
  static final RxMap<String, StoreProduct> coinProductsById =
      <String, StoreProduct>{}.obs;
  static final RxBool isReady = false.obs;

  static bool get isConfigured => _configured;

  static AppLifecycleListener? _lifecycle;

  static Future<void> init() async {
    if (_configured) return;

    // Until the store answers, use the last known status (saved from live
    // RevenueCat data), so a premium user never sees ads / upgrade UI.
    _setPremium(
      PrefService.getBool(PrefService.isPremium, defaultValue: false),
      save: false,
    );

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
      // Debug: full RevenueCat logs. Release: errors only (its default is
      // info, which prints purchase / customer details to logcat).
      await Purchases.setLogLevel(kDebugMode ? LogLevel.debug : LogLevel.error);
      final config = PurchasesConfiguration(apiKey);
      await Purchases.configure(config);
      _configured = true;
      // Live updates: purchase, renewal, expiry, refund, restore.
      Purchases.addCustomerInfoUpdateListener(_applyCustomerInfo);
      // Re-check with the store every time the app comes back.
      _lifecycle ??= AppLifecycleListener(
        onResume: () => unawaited(refreshCustomerInfo(fresh: true)),
      );
      // Saved backend user id (from guest login) → same RevenueCat user.
      final savedUserId = PrefService.getString(PrefService.userId).trim();
      if (savedUserId.isNotEmpty) {
        await _logInRevenueCat(savedUserId);
      }
      // Fresh from RevenueCat on every app start (not the SDK cache).
      await refreshCustomerInfo(fresh: true);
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
        debugPrint('💎 [RevenueCat] packages indexed: ${map.keys.join(', ')}');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] offerings error: $e');
      }
    }
  }

  /// After guest login: links RevenueCat to our backend user id, so the
  /// purchase belongs to that user. Saved, so it is applied again on the
  /// next start (also when RevenueCat is configured after login).
  static Future<void> logInUser(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return;
    await PrefService.setValue(PrefService.userId, id);
    if (!_configured) return; // init() logs in with the saved id.
    await _logInRevenueCat(id);
  }

  static Future<void> _logInRevenueCat(String id) async {
    try {
      final current = await Purchases.appUserID;
      if (current == id) return;
      final result = await Purchases.logIn(id);
      _applyCustomerInfo(result.customerInfo);
      LogEventManager.logRevenueCatLoginSuccess(
        userId: id,
        created: result.created,
        isPremium: isPremium.value,
      );
      if (kDebugMode) {
        debugPrint(
          '💎 [RevenueCat] logIn userId=$id created=${result.created}',
        );
      }
    } on PlatformException catch (e) {
      LogEventManager.logRevenueCatLoginFail(
        userId: id,
        reason: PurchasesErrorHelper.getErrorCode(e).name,
        errorMessage: e.message,
      );
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] logIn error: $e');
      }
    } catch (e) {
      LogEventManager.logRevenueCatLoginFail(
        userId: id,
        reason: 'exception',
        errorMessage: e.runtimeType.toString(),
      );
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] logIn error: $e');
      }
    }
  }

  /// Premium = an active RevenueCat entitlement (live data). [fresh] skips
  /// the SDK cache. On error (offline / store down) the last saved status
  /// is kept — never flipped by a failed request.
  static Future<void> refreshCustomerInfo({bool fresh = false}) async {
    if (!_configured) return;
    try {
      if (fresh) await Purchases.invalidateCustomerInfoCache();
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
    if (kDebugMode) {
      debugPrint(
        '💎 [RevenueCat] premium=$active '
        'entitlements=${info.entitlements.active.keys.join(', ')}',
      );
    }
    _setPremium(active);
  }

  /// Single place that turns premium on/off: reactive flags (UI + ads) and
  /// the saved copy used on the next cold start until RevenueCat answers.
  static void _setPremium(bool active, {bool save = true}) {
    isPremium.value = active;
    ADService.isPremiumRx.value = active;
    if (save) unawaited(PrefService.setValue(PrefService.isPremium, active));
  }

  /// Offerings resolved by RevenueCat Targeting, per placement id
  /// (e.g. `paywall1_placement` → `paywall1_offering`).
  static final RxMap<String, Offering> offeringsByPlacement =
      <String, Offering>{}.obs;

  /// The offering RevenueCat Targeting serves for [placementId]. Its
  /// packages (in dashboard order) are the plans on that paywall; prices
  /// come from the store products. Cached copy is returned on error.
  static Future<Offering?> loadPlacement(String placementId) async {
    final id = placementId.trim();
    if (id.isEmpty || !_configured) return offeringsByPlacement[id];
    try {
      final offering = await Purchases.getCurrentOfferingForPlacement(id);
      if (offering != null) {
        // Make each package buyable by its product id / package id.
        for (final p in offering.availablePackages) {
          final productId = p.storeProduct.identifier.trim();
          if (productId.isNotEmpty) packagesByPlanId[productId] = p;
        }
        offeringsByPlacement[id] = offering;
      }
      if (kDebugMode) {
        debugPrint(
          '💎 [RevenueCat] placement=$id offering=${offering?.identifier} '
          'packages=${offering?.availablePackages.map((p) => p.storeProduct.identifier).join(', ')}',
        );
      }
      return offering ?? offeringsByPlacement[id];
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] placement $id error: $e');
      }
      return offeringsByPlacement[id];
    }
  }

  static Package? packageForPlan(String planId) {
    final id = planId.trim();
    if (id.isEmpty) return null;
    return packagesByPlanId[id] ?? packagesByPlanId[id.toLowerCase()];
  }

  static StoreProduct? productForPlan(String planId) {
    return packageForPlan(planId)?.storeProduct ??
        coinProductsById[planId.trim()];
  }

  /// Loads the coin paywall's consumable products straight from the store
  /// (works even when they are not added to a RevenueCat offering).
  static Future<void> refreshCoinProducts(List<String> productIds) async {
    if (!_configured) return;
    final ids = productIds
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && packageForPlan(e) == null)
        .toSet()
        .toList();
    if (ids.isEmpty) return;
    try {
      final products = await Purchases.getProducts(
        ids,
        productCategory: ProductCategory.nonSubscription,
      );
      for (final p in products) {
        coinProductsById[p.identifier] = p;
      }
      if (kDebugMode) {
        debugPrint(
          '💎 [RevenueCat] coin products: '
          '${products.map((p) => p.identifier).join(', ')}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] coin products error: $e');
      }
    }
  }

  /// Buys a consumable coin pack. Success = the store charged; the backend
  /// (`purchases/sync`) credits the coins and the balance is refreshed.
  /// No entitlement check — coins are not a subscription.
  static Future<PurchaseOutcome> purchaseCoinPack(String planId) async {
    if (!_configured) {
      return const PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'not_configured',
      );
    }
    final package = packageForPlan(planId);
    final product = package == null ? coinProductsById[planId.trim()] : null;
    if (package == null && product == null) {
      if (kDebugMode) {
        debugPrint('💎 [RevenueCat] coin purchase — no product for $planId');
      }
      return const PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'product_not_found',
      );
    }
    try {
      final result = await Purchases.purchase(
        package != null
            ? PurchaseParams.package(package)
            : PurchaseParams.storeProduct(product!),
      );
      _applyCustomerInfo(result.customerInfo);
      final tx = result.storeTransaction;
      unawaited(
        syncPurchaseWithBackend(
          productId: tx.productIdentifier.isNotEmpty
              ? tx.productIdentifier
              : (package?.storeProduct.identifier ?? product!.identifier),
          transactionId: tx.transactionIdentifier,
        ),
      );
      return PurchaseOutcome(
        PurchaseStatus.success,
        transactionId: tx.transactionIdentifier,
      );
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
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
      return PurchaseOutcome(
        PurchaseStatus.failed,
        reason: 'exception',
        errorMessage: e.runtimeType.toString(),
      );
    }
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
        final trialDays = _periodToDays(
          intro.periodUnit,
          intro.periodNumberOfUnits,
        );
        final trialText = _formatTrialText(
          intro.periodUnit,
          intro.periodNumberOfUnits,
        );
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

  /// App-side `{trial_text}` — never uses the word "free" (store policy).
  static String _formatTrialText(PeriodUnit unit, int count) {
    if (count <= 0) return 'Trial';
    switch (unit) {
      case PeriodUnit.day:
        return '$count-Day Trial';
      case PeriodUnit.week:
        return '${count * 7}-Day Trial';
      case PeriodUnit.month:
        return '$count-Month Trial';
      case PeriodUnit.year:
        return '$count-Year Trial';
      case PeriodUnit.unknown:
        return 'Trial';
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
        // Then GET credits/me so the new balance shows everywhere.
        if (Get.isRegistered<HomeController>()) {
          unawaited(Get.find<HomeController>().fetchCredits());
        } else {
          unawaited(_fetchCreditsDirect());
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

  /// GET `credits/me` when Home is not open yet (e.g. onboarding paywall):
  /// saves the balance so Home shows it when it opens.
  static Future<void> _fetchCreditsDirect() async {
    try {
      final response = await ApiService.get(url: '${baseUrl}credits/me');
      if (response == null || response.statusCode != 200) return;
      final decoded = jsonDecode(response.body);
      if (decoded is Map &&
          decoded['success'] == true &&
          decoded['data'] is Map) {
        final credits = (decoded['data']['credits'] as num?)?.toInt();
        if (credits != null) {
          await PrefService.setValue(PrefService.userCredits, credits);
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('💎 [PurchaseSync] credits/me error: $e');
    }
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
