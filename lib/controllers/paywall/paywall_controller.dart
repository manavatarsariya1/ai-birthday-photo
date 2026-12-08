import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../data/models/paywall_config_model.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../data/models/paywall_plan_model.dart';
import '../../data/models/revenuecat_plans.dart';
import '../../data/models/subscription_offer_info.dart';
import '../../routes/app_routes.dart';
import '../../controllers/home/home_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/log_event_manager.dart';
import '../../services/paywall_flow_service.dart';
import '../../services/remote_config_service.dart';
import '../../services/revenue_cat_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/paywall_offer_text.dart';
import '../../utils/pref_service.dart';
import '../../utils/restore_purchase_helper.dart';

class PaywallController extends GetxController {
  final RxString selectedPlanId = ''.obs;
  final Rx<PaywallConfig> config = const PaywallConfig().obs;
  final RxBool isCloseVisible = false.obs;
  final RxBool isPurchasing = false.obs;

  /// Plans of the RevenueCat offering for [PaywallConfig.placementId] — which
  /// plans, their order and prices all come from RevenueCat.
  final RxList<PaywallPlanConfig> rcPlans = <PaywallPlanConfig>[].obs;

  /// "View all" sheet plans (offering for `view_all.placement_id`).
  final RxList<PaywallPlanConfig> viewAllPlans = <PaywallPlanConfig>[].obs;
  String _viewAllDefault = '';

  /// True until the placement's offering has been fetched once.
  final RxBool isLoadingPlans = true.obs;

  late final PaywallRouteArgs routeArgs;
  PaywallFlowContext get flow => routeArgs.flow;

  /// Coin paywall (subscribed users buying coins).
  bool get isCoin => routeArgs.isCoin;

  /// Event prefix: coin paywall has its own events (`coin_paywall_*`).
  String get _ev => isCoin ? 'coin_paywall' : 'paywall';

  /// Current coin balance (coin paywall analytics).
  int get coinBalance => Get.isRegistered<HomeController>()
      ? Get.find<HomeController>().coinsCount.value
      : PrefService.getInt(PrefService.userCredits);

  /// RC key this screen reads (for analytics).
  String get rcKey => isCoin
      ? RemoteConfigService.resolveCoinPaywallConfigKey()
      : RemoteConfigService.resolvePaywallConfigKey();

  List<PaywallCarouselModel> get carouselItems =>
      config.value.toCarouselUiModels();

  List<String> get features => config.value.benefits;

  /// Plans with RevenueCat trial/intro-aware RC text.
  List<PaywallPlanModel> get plans {
    // Depend on packages map so UI rebuilds when offerings load.
    final _ = RevenueCatService.packagesByPlanId.length;
    return rcPlans.map(_toUiPlan).toList();
  }

  PaywallPlanConfig? get selectedPlanConfig =>
      _planConfig(selectedPlanId.value);

  SubscriptionOfferInfo offerFor(String planId) =>
      RevenueCatService.offerInfoForPlan(planId);

  /// Per-selected-plan footer (falls back to screen-level footer_text).
  String get selectedFooterText {
    final plan = selectedPlanConfig;
    if (plan == null) return config.value.footerText;
    return PaywallOfferText.planFooter(
      plan,
      offerFor(plan.planId),
      screenFooter: config.value.footerText,
    );
  }

  /// Line above Continue for the selected plan: trial / intro subtitle when
  /// the store offers one, else `plan_subtitle`. Empty → nothing shown.
  String get selectedSubtitleText {
    final plan = selectedPlanConfig;
    if (plan == null) return '';
    return PaywallOfferText.planSubtitle(plan, offerFor(plan.planId)).trim();
  }

  /// Per-selected-plan CTA (trial/intro templates from RC when applicable).
  String get selectedCtaText {
    final plan = selectedPlanConfig;
    if (plan == null) return config.value.ctaButtonText;
    return PaywallOfferText.planCta(
      plan,
      offerFor(plan.planId),
      screenCta: config.value.ctaButtonText,
    );
  }

  PaywallPlanModel _toUiPlan(PaywallPlanConfig plan) {
    final offer = offerFor(plan.planId);
    return PaywallPlanModel(
      id: plan.planId,
      title: plan.planTitle,
      price: PaywallOfferText.planPrice(plan, offer),
      period: PaywallOfferText.planPeriod(plan, offer),
      credits: PaywallOfferText.planCredits(plan, offer),
      discountBadge: plan.showBadge && plan.badgeText.trim().isNotEmpty
          ? plan.badgeText
          : null,
    );
  }

  @override
  void onInit() {
    super.onInit();
    routeArgs = _resolveRouteArgs();
    _loadConfig(forceRefresh: true);
    _scheduleCloseButton();
    unawaited(_refreshStore());
    // Subscription paywall: leave as soon as the user is (or becomes) an
    // active subscriber — e.g. the store answers late, or a renewal /
    // restore lands while this screen is open. Purchase / restore started
    // here leave by themselves after their analytics.
    if (!isCoin) {
      _premiumWorker = ever<bool>(RevenueCatService.isPremium, (active) {
        if (active && !isPurchasing.value && !_isRestoring) {
          _leaveAfterPurchase();
        }
      });
      if (RevenueCatService.isPremium.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isClosed) _leaveAfterPurchase();
        });
      }
    }
  }

  Worker? _premiumWorker;
  bool _isRestoring = false;
  bool _hasLeft = false;

  @override
  void onClose() {
    _premiumWorker?.dispose();
    super.onClose();
  }

  @override
  void onReady() {
    super.onReady();
    // Re-read after first frame in case RC finished activating late.
    _loadConfig(forceRefresh: true);
    unawaited(_refreshStore());
  }

  Future<void> _refreshStore() async {
    await RevenueCatService.init();
    await RevenueCatService.refreshOfferings();
    await _loadPlans();
    if (!isClosed) update();
  }

  /// Plans from RevenueCat Targeting: the offering served for the config's
  /// placement id. Order = package order in the dashboard; prices from the
  /// store products. Keeps the last plans if RevenueCat can't be reached.
  Future<void> _loadPlans() async {
    final cfg = config.value;
    final offering = await RevenueCatService.loadPlacement(cfg.placementId);
    if (isClosed) return;
    if (offering != null) {
      final list = RevenueCatPlans.fromOffering(
        offering,
        config: cfg,
        isCoin: isCoin,
        planTexts: cfg.planTexts,
      );
      rcPlans.assignAll(list);
      if (!list.any((p) => p.planId == selectedPlanId.value)) {
        selectedPlanId.value = RevenueCatPlans.defaultSelected(
          offering,
          list,
          preferred: cfg.defaultSelectedPlan,
          isCoin: isCoin,
        );
      }
    }
    if (!isCoin && cfg.viewAll.enabled && cfg.viewAll.placementId.isNotEmpty) {
      final viewAll = await RevenueCatService.loadPlacement(
        cfg.viewAll.placementId,
      );
      if (isClosed) return;
      if (viewAll != null) {
        final list = RevenueCatPlans.fromOffering(
          viewAll,
          config: cfg,
          isCoin: false,
          planTexts: cfg.viewAll.planTexts,
        );
        viewAllPlans.assignAll(list);
        _viewAllDefault = RevenueCatPlans.defaultSelected(
          viewAll,
          list,
          preferred: cfg.viewAll.defaultSelectedPlan,
        );
      }
    }
    isLoadingPlans.value = false;
  }

  PaywallRouteArgs _resolveRouteArgs() {
    final args = Get.arguments;
    if (args is PaywallRouteArgs) return args;
    // Fallback = inapp soft flow from RC.
    final flow = RemoteConfigService.getPaywallFlowConfig().inapp;
    return PaywallRouteArgs(source: PaywallFlowSource.inapp, flow: flow);
  }

  void _scheduleCloseButton() {
    // Coin paywall: close shows at once, no delay.
    if (isCoin) {
      isCloseVisible.value = true;
      return;
    }
    if (flow.isHardPaywall || !flow.showCloseButton) {
      isCloseVisible.value = false;
      return;
    }
    final delay = flow.closeButtonDelaySeconds;
    if (delay <= 0) {
      isCloseVisible.value = true;
      return;
    }
    isCloseVisible.value = false;
    Future<void>.delayed(Duration(seconds: delay), () {
      if (!isClosed) isCloseVisible.value = true;
    });
  }

  Future<void> reloadFromRemote() async {
    await RemoteConfigService.fetchLatestConfig();
    _loadConfig(forceRefresh: true);
    // RC may have brought a new placement id.
    await _loadPlans();
  }

  void _loadConfig({bool forceRefresh = false}) {
    final loaded = isCoin
        ? RemoteConfigService.getCoinPaywallConfig(forceRefresh: forceRefresh)
        : RemoteConfigService.getPaywallConfig(forceRefresh: forceRefresh);
    config.value = loaded;
  }

  void selectPlan(String planId) {
    selectedPlanId.value = planId;
    LogEventManager.logEvent('${_ev}_plan_select_click', planDetails(planId));
  }

  bool get canSystemBack =>
      isCoin || (!flow.isHardPaywall && !flow.blockSystemBack);

  void onCloseTap() {
    if (!_canClose) return;
    if (isCoin) {
      LogEventManager.logEvent(
        'coin_paywall_close_click',
        planDetails(selectedPlanId.value),
      );
    } else {
      LogEventManager.logBackClick(AnalyticsScreen.paywall);
    }
    _close();
  }

  /// Android back / back gesture. Does nothing until the close button is
  /// visible (and never on a hard paywall or when RC blocks system back);
  /// then it closes exactly like the close button.
  void onSystemBack() {
    if (!canSystemBack || !_canClose) return;
    if (isCoin) {
      LogEventManager.logEvent('coin_paywall_close_click', {
        ...planDetails(selectedPlanId.value),
        'source': BackSource.system.name,
      });
    } else {
      LogEventManager.logBackClick(
        AnalyticsScreen.paywall,
        source: BackSource.system,
      );
    }
    _close();
  }

  bool get _canClose => isCoin || (!flow.isHardPaywall && isCloseVisible.value);

  void _close() {
    // Coin paywall: just leave — no offer dialog, no close ad.
    if (isCoin) {
      _leaveAfterPurchase();
      return;
    }
    unawaited(
      PaywallFlowService.handleClose(
        args: routeArgs,
        onOfferClaimed: _purchaseOfferPlan,
      ),
    );
  }

  void onRestoreTap() {
    LogEventManager.logEvent('${_ev}_restore_click');
    unawaited(_restore());
  }

  /// Shared restore flow: loader, then a success / "nothing found" / error
  /// message. Repeat taps while it runs are ignored.
  Future<void> _restore() async {
    if (RestorePurchaseHelper.isBusy) return;
    final paywallSource = routeArgs.source.name;
    _isRestoring = true;
    final PurchaseOutcome? outcome;
    try {
      outcome = await RestorePurchaseHelper.run();
    } finally {
      _isRestoring = false;
    }
    if (outcome == null || isClosed) return;
    if (outcome.isSuccess) {
      LogEventManager.logPaywallRestoreSuccess(paywallSource: paywallSource);
      _leaveAfterPurchase();
    } else {
      LogEventManager.logPaywallRestoreFailed(
        reason: outcome.reason,
        paywallSource: paywallSource,
        errorMessage: outcome.errorMessage,
      );
    }
  }

  /// Continue / Subscribe on the paywall ([purchaseSource] `paywall`) or in
  /// the "View all" sheet (`plans_sheet`). Buys the selected plan.
  void onContinueTap({String purchaseSource = 'paywall'}) {
    LogEventManager.logEvent(
      isCoin ? 'coin_paywall_buy_click' : 'paywall_subscribe_click',
      {...planDetails(selectedPlanId.value), 'purchase_source': purchaseSource},
    );
    unawaited(_purchase(selectedPlanId.value, purchaseSource: purchaseSource));
  }

  /// Offer dialog "Claim": buys the OFFER's plan (`plan_id` in the offer
  /// dialog config), not the plan selected on the paywall.
  void _purchaseOfferPlan(String offerPlanId) {
    final planId = offerPlanId.trim().isNotEmpty
        ? offerPlanId.trim()
        : selectedPlanId.value;
    unawaited(_purchase(planId, purchaseSource: 'offer_dialog'));
  }

  /// The plan's RC config, also from the "View all" sheet list.
  PaywallPlanConfig? _planConfig(String planId) {
    for (final p in rcPlans) {
      if (p.planId == planId) return p;
    }
    for (final p in viewAllPlans) {
      if (p.planId == planId) return p;
    }
    return null;
  }

  /// Full plan details for analytics (plan select / buy / purchase).
  Map<String, Object> planDetails(String planId) {
    final product = RevenueCatService.productForPlan(planId);
    final plan = _planConfig(planId);
    final offer = offerFor(planId);
    final common = <String, Object>{
      'plan_id': planId,
      'plan_title': plan?.planTitle ?? '',
      'product_id': product?.identifier ?? '',
      'price': product?.price ?? 0,
      'currency': product?.currencyCode ?? '',
      'price_string': product?.priceString ?? '',
      if (plan != null && plan.showBadge && plan.badgeText.trim().isNotEmpty)
        'badge': plan.badgeText.trim(),
    };
    if (isCoin) {
      return {
        ...common,
        'coins': plan?.coins ?? 0,
        'entry': routeArgs.entry.isNotEmpty ? routeArgs.entry : 'unknown',
        'coin_balance': coinBalance,
      };
    }
    final offerType = offer.hasTrial
        ? 'trial'
        : offer.hasIntro
        ? 'intro'
        : 'none';
    return {
      ...common,
      if (plan != null && plan.planSubtitle.isNotEmpty)
        'plan_subtitle': plan.planSubtitle,
      if (plan != null && PaywallOfferText.planCredits(plan, offer).isNotEmpty)
        'plan_credits': PaywallOfferText.planCredits(plan, offer),
      if (offer.hasIntro) 'intro_price': offer.introPrice,
      if (offer.hasTrial && offer.trialDays.isNotEmpty)
        'trial_days': offer.trialDays,
      'offer_type': offerType,
      'is_trial': offer.hasTrial,
      'paywall_source': routeArgs.source.name,
    };
  }

  /// Plan params shared by every purchase event of one attempt.
  Map<String, Object> _purchaseParams(String planId, String purchaseSource) => {
    ...planDetails(planId),
    'purchase_source': purchaseSource,
  };

  Future<void> _purchase(
    String planId, {
    required String purchaseSource,
  }) async {
    if (isPurchasing.value) return;
    isPurchasing.value = true;
    final params = _purchaseParams(planId, purchaseSource);
    final clock = Stopwatch()..start();
    if (isCoin) {
      LogEventManager.logEvent('coin_paywall_purchase_started', params);
    } else {
      LogEventManager.logPaywallPurchaseStarted(params);
    }
    try {
      final outcome = isCoin
          ? await RevenueCatService.purchaseCoinPack(planId)
          : await RevenueCatService.purchasePlan(planId);
      final result = {...params, 'duration_sec': clock.elapsed.inSeconds};
      switch (outcome.status) {
        case PurchaseStatus.success:
          final txId = outcome.transactionId ?? '';
          final success = {
            ...result,
            if (txId.isNotEmpty) 'transaction_id': txId,
          };
          if (isCoin) {
            LogEventManager.logEvent('coin_paywall_purchase_success', success);
          } else {
            LogEventManager.logPaywallPurchaseSuccess(success);
          }
          _logCommonPurchaseSuccess(params);
          _leaveAfterPurchase();
        case PurchaseStatus.cancelled:
          if (isCoin) {
            LogEventManager.logEvent('coin_paywall_purchase_cancelled', {
              ...result,
              'reason': 'user_cancelled',
            });
          } else {
            LogEventManager.logPaywallPurchaseCancelled(result);
          }
        case PurchaseStatus.failed:
          if (isCoin) {
            LogEventManager.logEvent('coin_paywall_purchase_failed', {
              ...result,
              'reason': outcome.reason,
              if ((outcome.errorMessage ?? '').isNotEmpty)
                'error_message': outcome.errorMessage!,
            });
          } else {
            LogEventManager.logPaywallPurchaseFailed(
              result,
              reason: outcome.reason,
              errorMessage: outcome.errorMessage,
            );
          }
      }
    } finally {
      if (!isClosed) isPurchasing.value = false;
    }
  }

  /// Common `purchase_success` (all purchase types). Value is what the user
  /// pays now: 0 for a free trial, the intro price for an intro offer.
  void _logCommonPurchaseSuccess(Map<String, Object> params) {
    final planId = params['plan_id'] as String;
    final product = RevenueCatService.productForPlan(planId);
    final offer = offerFor(planId);
    if (isCoin) {
      LogEventManager.logPurchaseSuccess(
        planId: planId,
        purchaseType: 'coins',
        value: product?.price ?? 0,
        currency: product?.currencyCode ?? '',
        coins: _planConfig(planId)?.coins ?? 0,
        isTrial: false,
        source: params['purchase_source'] as String,
      );
      return;
    }
    final double value = offer.hasTrial
        ? 0
        : offer.hasIntro
        ? (product?.introductoryPrice?.price ?? product?.price ?? 0)
        : (product?.price ?? 0);
    LogEventManager.logPurchaseSuccess(
      planId: planId,
      purchaseType: 'subscription',
      value: value,
      currency: product?.currencyCode ?? '',
      coins: 0,
      isTrial: offer.hasTrial,
      source: params['purchase_source'] as String,
      regularPrice: product?.price ?? 0,
    );
  }

  void _leaveAfterPurchase() {
    // Purchase / restore / premium listener may all ask — leave only once.
    if (_hasLeft) return;
    _hasLeft = true;
    // Restore / premium can land while the "View all" sheet is open:
    // close it first so the paywall itself is what we leave.
    if (Get.isBottomSheetOpen ?? false) Get.back();
    if (routeArgs.source == PaywallFlowSource.inapp &&
        (Get.key.currentState?.canPop() ?? false)) {
      Get.back();
      return;
    }
    Get.offAllNamed(AppRoutes.home);
  }

  void onTermsTap() {
    LogEventManager.logEvent('${_ev}_terms_click');
    openExternalUrl(termsAndConditionsUrl);
  }

  void onPrivacyTap() {
    LogEventManager.logEvent('${_ev}_privacy_click');
    openExternalUrl(privacyPolicyUrl);
  }

  static const String _plansSheet = 'paywall_plans_sheet';

  void onViewAllTap() {
    LogEventManager.logEvent('paywall_view_all_plans_click');
    final viewAll = config.value.viewAll;
    if (!viewAll.enabled) return;

    final sheetPlans = viewAllPlans.toList();
    var sheetSelected = _viewAllDefault.isNotEmpty
        ? _viewAllDefault
        : (sheetPlans.isNotEmpty
              ? sheetPlans.first.planId
              : selectedPlanId.value);

    Get.bottomSheet(
      SafeArea(
        child: StatefulBuilder(
          builder: (context, setModalState) {
            PaywallPlanConfig? selected;
            for (final p in sheetPlans) {
              if (p.planId == sheetSelected) selected = p;
            }
            // Same rules as the main screen: trial / intro aware subtitle
            // above the button, CTA from the offer, footer below the button.
            final selectedOffer = selected == null
                ? null
                : offerFor(selected.planId);
            final subtitle = selected == null
                ? ''
                : PaywallOfferText.planSubtitle(
                    selected,
                    selectedOffer!,
                  ).trim();
            final footer = selected == null
                ? config.value.footerText.trim()
                : PaywallOfferText.planFooter(
                    selected,
                    selectedOffer!,
                    screenFooter: config.value.footerText,
                  ).trim();
            final cta = selected == null
                ? config.value.ctaButtonText
                : PaywallOfferText.planCta(
                    selected,
                    selectedOffer!,
                    screenCta: config.value.ctaButtonText,
                  );

            return Container(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
              decoration: BoxDecoration(
                color: AppColors.backgroundColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: CommonText.text(
                            title: viewAll.sheetTitle.isNotEmpty
                                ? viewAll.sheetTitle
                                : config.value.screenTitle,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            textColor: AppColors.blackColor.withValues(
                              alpha: 0.85,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        GestureDetector(
                          onTap: () {
                            LogEventManager.logClick(_plansSheet, 'close');
                            Get.back();
                          },
                          // No close text in RC → plain × icon.
                          child: viewAll.closeText.isNotEmpty
                              ? ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: 110.w),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: CommonText.text(
                                      title: viewAll.closeText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      maxLines: 1,
                                      textColor: AppColors.blackColor
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.close,
                                  size: 20.r,
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    if (viewAll.sheetSubtitle.isNotEmpty) ...[
                      SizedBox(height: 6.h),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CommonText.text(
                          title: viewAll.sheetSubtitle,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          textColor: AppColors.blackColor.withValues(
                            alpha: 0.55,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: 16.h),
                    ...sheetPlans.map((plan) {
                      final isSelected = sheetSelected == plan.planId;
                      // Prices only from RevenueCat — never RC display_price.
                      final planOffer = offerFor(plan.planId);
                      final price = PaywallOfferText.planPrice(plan, planOffer);
                      // Trial / intro credits when that offer is active.
                      final planCredits = PaywallOfferText.planCredits(
                        plan,
                        planOffer,
                      );
                      // Trial / intro text next to the price when active.
                      final planPeriod = PaywallOfferText.planPeriod(
                        plan,
                        planOffer,
                      );
                      final hasBadge =
                          plan.showBadge && plan.badgeText.trim().isNotEmpty;
                      return Padding(
                        padding: EdgeInsets.only(
                          top: hasBadge ? 8.h : 0,
                          bottom: 10.h,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            LogEventManager.logClick(_plansSheet, 'plan', {
                              'plan': plan.planId,
                            });
                            setModalState(() => sheetSelected = plan.planId);
                          },
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(isSelected ? 1.5 : 1),
                                decoration: BoxDecoration(
                                  gradient: isSelected
                                      ? AppColors.primaryGradient
                                      : null,
                                  color: isSelected
                                      ? null
                                      : AppColors.borderColor,
                                  borderRadius: BorderRadius.circular(16.r),
                                ),
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.fromLTRB(
                                    14.w,
                                    hasBadge ? 16.h : 12.h,
                                    14.w,
                                    12.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFFFF5FC)
                                        : AppColors.whiteColor,
                                    borderRadius: BorderRadius.circular(14.5.r),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            CommonText.text(
                                              title: plan.planTitle,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              textColor: AppColors.blackColor,
                                            ),
                                            if (planCredits.isNotEmpty) ...[
                                              SizedBox(height: 2.h),
                                              CommonText.text(
                                                title: planCredits,
                                                fontSize: 12,
                                                textColor: AppColors.blackColor
                                                    .withValues(alpha: 0.55),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: 8.w),
                                      // Price + period: capped width, shrinks
                                      // to fit instead of squeezing the title.
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: 140.w,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.baseline,
                                            textBaseline:
                                                TextBaseline.alphabetic,
                                            children: [
                                              CommonText.text(
                                                title: price,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                maxLines: 1,
                                                textColor: AppColors.blackColor,
                                              ),
                                              if (planPeriod.isNotEmpty) ...[
                                                SizedBox(width: 2.w),
                                                CommonText.text(
                                                  title: planPeriod,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w400,
                                                  maxLines: 1,
                                                  textColor: AppColors
                                                      .blackColor
                                                      .withValues(alpha: 0.5),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (hasBadge)
                                Positioned(
                                  top: -10.h,
                                  left: 14.w,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 3.h,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: AppColors.primaryGradient,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primaryPink
                                              .withValues(alpha: 0.28),
                                          blurRadius: 6.r,
                                          offset: Offset(0, 2.h),
                                        ),
                                      ],
                                    ),
                                    child: CommonText.text(
                                      title: plan.badgeText,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      textColor: AppColors.whiteColor,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    // Subtitle / button / footer / links: only what RC gives.
                    if (subtitle.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      CommonText.text(
                        title: subtitle,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        textColor: AppColors.blackColor.withValues(alpha: 0.7),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                    ],
                    if (cta.trim().isNotEmpty) ...[
                      SizedBox(height: subtitle.isNotEmpty ? 8.h : 12.h),
                      CommonButton.primary(
                        title: cta.trim(),
                        onTap: () {
                          selectPlan(sheetSelected);
                          Get.back();
                          onContinueTap(purchaseSource: 'plans_sheet');
                        },
                      ),
                    ],
                    if (footer.isNotEmpty) ...[
                      SizedBox(height: 8.h),
                      CommonText.text(
                        title: footer,
                        fontSize: 11,
                        textColor: AppColors.blackColor.withValues(alpha: 0.55),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                    ],
                    Builder(
                      builder: (_) {
                        final links = <Widget>[
                          if (viewAll.restoreText.isNotEmpty)
                            _sheetLink(viewAll.restoreText, onRestoreTap),
                          if (viewAll.termsText.isNotEmpty)
                            _sheetLink(viewAll.termsText, onTermsTap),
                          if (viewAll.privacyText.isNotEmpty)
                            _sheetLink(viewAll.privacyText, onPrivacyTap),
                        ];
                        if (links.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: EdgeInsets.only(top: 10.h),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < links.length; i++) ...[
                                  if (i > 0)
                                    Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                      ),
                                      child: CommonText.text(
                                        title: '|',
                                        fontSize: 11,
                                        textColor: AppColors.blackColor
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                  links[i],
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _sheetLink(String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: CommonText.text(
        title: title,
        fontSize: 11,
        textColor: AppColors.primaryPink,
        decoration: TextDecoration.underline,
      ),
    );
  }
}
