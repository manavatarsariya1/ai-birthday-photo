import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../data/models/paywall_flow_model.dart';
import '../routes/app_routes.dart';
import '../services/ad_service/ad_services.dart';
import '../services/remote_config_service.dart';
import '../ui/paywall/widgets/offer_dialog.dart';
import '../utils/pref_service.dart';

/// Opens paywall and applies close behavior from RC paywall_flow.
class PaywallFlowService {
  PaywallFlowService._();

  static const String _prefInappCloseAdShown = 'paywall_inapp_close_ad_shown';
  static bool _reopenShownThisSession = false;

  static PaywallFlowConfig get _flow =>
      RemoteConfigService.getPaywallFlowConfig();

  /// After onboarding finish / skip.
  static Future<void> openAfterOnboarding() async {
    final ctx = _flow.onboarding;
    // Active subscription (e.g. reinstall / restored) → straight to home.
    if (!ctx.enabled || ADService.isSubscribed()) {
      Get.offAllNamed(AppRoutes.home);
      return;
    }
    await _open(
      source: PaywallFlowSource.onboarding,
      flow: ctx,
      replaceStack: true,
    );
  }

  /// Returning-user cold start reopen paywall (RC `reopen_flow`).
  /// Returns true when paywall was opened (caller should not navigate to home).
  static Future<bool> openOnReopenIfNeeded({bool replaceStack = true}) async {
    if (_reopenShownThisSession) return false;
    if (ADService.isSubscribed()) return false;

    final ctx = _flow.reopen;
    if (!ctx.enabled) return false;

    _reopenShownThisSession = true;
    await _open(
      source: PaywallFlowSource.reopen,
      flow: ctx,
      replaceStack: replaceStack,
    );
    return true;
  }

  /// In-app entry (coins, premium, unlock CTAs, etc.).
  /// Never for an active subscriber (they already have everything).
  static Future<void> openInApp() async {
    if (ADService.isSubscribed()) {
      if (kDebugMode) {
        debugPrint('💳 [PaywallFlow] in-app skipped — already subscribed');
      }
      return;
    }
    final ctx = _flow.inapp;
    await _open(
      source: PaywallFlowSource.inapp,
      flow: ctx,
      replaceStack: false,
    );
  }

  /// Coin icon / insufficient coins: subscribed users get the coin paywall
  /// (buy coins); everyone else gets the normal subscription paywall.
  /// [entry] (analytics): `coin_icon` or `insufficient_coins`.
  static Future<void> openForCoins({required String entry}) async {
    if (ADService.isSubscribed()) {
      await openCoinPaywall(entry: entry);
    } else {
      await openInApp();
    }
  }

  /// Coin paywall — content from RC `*_coin_paywall_config_v1_0_1`.
  /// Close button shows at once; no offer dialog, no close ad.
  static Future<void> openCoinPaywall({String entry = ''}) async {
    await _open(
      source: PaywallFlowSource.inapp,
      flow: const PaywallFlowContext(
        showCloseButton: true,
        closeButtonDelaySeconds: 0,
        openSpecialOfferOnClose: false,
        adsOnClose: false,
        adsOnCloseFirstTime: false,
      ),
      replaceStack: false,
      isCoin: true,
      entry: entry,
    );
  }

  static Future<void> _open({
    required PaywallFlowSource source,
    required PaywallFlowContext flow,
    required bool replaceStack,
    bool isCoin = false,
    String entry = '',
  }) async {
    // Final guard for every path: an active subscriber never sees the
    // subscription paywall (only the coin paywall, to buy extra coins).
    if (!isCoin && ADService.isSubscribed()) {
      if (kDebugMode) {
        debugPrint('💳 [PaywallFlow] skipped source=$source — subscribed');
      }
      if (replaceStack) Get.offAllNamed(AppRoutes.home);
      return;
    }
    if (kDebugMode) {
      debugPrint(
        '💳 [PaywallFlow] open source=$source type=${flow.paywallType} '
        'hard=${flow.isHardPaywall} closeDelay=${flow.closeButtonDelaySeconds}',
      );
    }

    final args = PaywallRouteArgs(
      source: source,
      flow: flow,
      isCoin: isCoin,
      entry: entry,
    );
    if (replaceStack) {
      await Get.offAllNamed(AppRoutes.paywall, arguments: args);
    } else if (Get.currentRoute == AppRoutes.paywall) {
      // Already on paywall — refresh args via re-navigation.
      await Get.offNamed(AppRoutes.paywall, arguments: args);
    } else {
      await Get.toNamed(AppRoutes.paywall, arguments: args);
    }
  }

  /// Close / leave paywall using current flow rules.
  ///
  /// Order (same as measure_tape):
  /// 1) offer dialog (if enabled) → dismiss continues, claim purchases & exits
  /// 2) close ad (if ads_on_close) → await dismiss/skip
  /// 3) redirect / pop
  static Future<void> handleClose({
    required PaywallRouteArgs args,

    /// Called with the offer dialog's `plan_id` when the user claims it.
    required void Function(String offerPlanId) onOfferClaimed,
  }) async {
    final flow = args.flow;

    if (flow.isHardPaywall) {
      if (kDebugMode) {
        debugPrint('💳 [PaywallFlow] hard paywall — close ignored');
      }
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '💳 [PaywallFlow] close source=${args.source} '
        'offer=${flow.openSpecialOfferOnClose} ads=${flow.adsOnClose}',
      );
    }

    // 1) Special offer first (if configured).
    if (flow.openSpecialOfferOnClose) {
      final claimedPlanId = await OfferDialog.show(
        showCloseButton: flow.specialOfferShowCloseButton,
        closeButtonDelaySeconds: flow.specialOfferCloseButtonDelaySeconds,
      );
      if (claimedPlanId != null) {
        // Buy the offer's own plan, not the plan selected on the paywall.
        onOfferClaimed(claimedPlanId);
        return;
      }
      // Dismissed → fall through to optional close ad, then leave.
    }

    // 2) Close ad only when flow says so; otherwise leave directly.
    await _maybeShowCloseAd(args);

    // 3) Leave paywall.
    _redirectAfterClose(args);
  }

  static Future<void> _maybeShowCloseAd(PaywallRouteArgs args) async {
    final flow = args.flow;
    var shouldShow = flow.adsOnClose;

    // First in-app close can still show when ads_on_close_first_time is true.
    if (args.source == PaywallFlowSource.inapp && flow.adsOnCloseFirstTime) {
      final already = PrefService.getBool(
        _prefInappCloseAdShown,
        defaultValue: false,
      );
      if (!already) {
        shouldShow = true;
        await PrefService.setValue(_prefInappCloseAdShown, true);
      }
    }

    if (!shouldShow) {
      if (kDebugMode) {
        debugPrint('💳 [PaywallFlow] close ad skipped (ads_on_close=false)');
      }
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '💳 [PaywallFlow] showing close ad '
        '(source=${args.source}, type=${flow.adType})',
      );
    }

    await ADService.showPaywallCloseAd(adType: flow.adType);
  }

  static void _redirectAfterClose(PaywallRouteArgs args) {
    final redirect = args.flow.onCloseRedirect.trim().toLowerCase();
    final canPop = Get.key.currentState?.canPop() ?? false;

    if (args.source == PaywallFlowSource.inapp && canPop) {
      Get.back();
      return;
    }

    switch (redirect) {
      case 'home':
        Get.offAllNamed(AppRoutes.home);
        break;
      case 'onboarding':
        Get.offAllNamed(AppRoutes.onboarding);
        break;
      default:
        if (canPop) {
          Get.back();
        } else {
          Get.offAllNamed(AppRoutes.home);
        }
    }
  }
}
