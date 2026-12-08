import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../data/models/paywall_config_model.dart';
import '../../data/models/paywall_flow_model.dart';
import '../../data/models/paywall_plan_model.dart';
import '../../data/models/subscription_offer_info.dart';
import '../../routes/app_routes.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/log_event_manager.dart';
import '../../services/paywall_flow_service.dart';
import '../../services/remote_config_service.dart';
import '../../services/revenue_cat_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/paywall_offer_text.dart';

class PaywallController extends GetxController {
  final RxString selectedPlanId = ''.obs;
  final Rx<PaywallConfig> config = const PaywallConfig().obs;
  final RxBool isCloseVisible = false.obs;
  final RxBool isPurchasing = false.obs;

  late final PaywallRouteArgs routeArgs;
  PaywallFlowContext get flow => routeArgs.flow;

  /// Coin paywall (subscribed users buying coins).
  bool get isCoin => routeArgs.isCoin;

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
    return config.value.orderedPlans.map(_toUiPlan).toList();
  }

  PaywallPlanConfig? get selectedPlanConfig =>
      config.value.planById(selectedPlanId.value);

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
      credits: PaywallOfferText.planSubtitle(plan, offer),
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
    if (isCoin) {
      await RevenueCatService.refreshCoinProducts(
        config.value.plans.map((p) => p.planId).toList(),
      );
    }
    if (!isClosed) update();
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
    if (isCoin) {
      // RC may have brought new coin product ids.
      await RevenueCatService.refreshCoinProducts(
        config.value.plans.map((p) => p.planId).toList(),
      );
    }
  }

  void _loadConfig({bool forceRefresh = false}) {
    final loaded = isCoin
        ? RemoteConfigService.getCoinPaywallConfig(forceRefresh: forceRefresh)
        : RemoteConfigService.getPaywallConfig(forceRefresh: forceRefresh);
    config.value = loaded;

    final preferred = loaded.defaultSelectedPlan.trim();
    final ordered = loaded.orderedPlans;
    if (preferred.isNotEmpty && ordered.any((p) => p.planId == preferred)) {
      selectedPlanId.value = preferred;
    } else if (ordered.isNotEmpty) {
      selectedPlanId.value = ordered.first.planId;
    } else {
      selectedPlanId.value = '';
    }
  }

  void selectPlan(String planId) {
    selectedPlanId.value = planId;
    LogEventManager.logEvent('paywall_plan_select_click', {'plan': planId});
  }

  bool get canSystemBack =>
      isCoin || (!flow.isHardPaywall && !flow.blockSystemBack);

  void onCloseTap() {
    if (!_canClose) return;
    LogEventManager.logBackClick(AnalyticsScreen.paywall);
    _close();
  }

  /// System back is logged by the screen (source=system), not here.
  void onSystemBack() {
    if (!canSystemBack || !_canClose) return;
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
    LogEventManager.logEvent('paywall_restore_click');
    unawaited(_restore());
  }

  Future<void> _restore() async {
    final paywallSource = routeArgs.source.name;
    final outcome = await RevenueCatService.restorePurchases();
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
    LogEventManager.logEvent('paywall_subscribe_click', {
      'plan': selectedPlanId.value,
      'purchase_source': purchaseSource,
    });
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

  /// Plan params shared by every purchase event of one attempt.
  Map<String, Object> _purchaseParams(String planId, String purchaseSource) {
    final product = RevenueCatService.productForPlan(planId);
    final offer = offerFor(planId);
    final offerType = offer.hasTrial
        ? 'trial'
        : offer.hasIntro
        ? 'intro'
        : 'none';
    return {
      'plan_id': planId,
      'product_id': product?.identifier ?? '',
      'price': product?.price ?? 0,
      'currency': product?.currencyCode ?? '',
      'price_string': product?.priceString ?? '',
      if (offer.hasIntro) 'intro_price': offer.introPrice,
      if (offer.hasTrial && offer.trialDays.isNotEmpty)
        'trial_days': offer.trialDays,
      'offer_type': offerType,
      'is_trial': offer.hasTrial,
      'purchase_source': purchaseSource,
      'paywall_source': routeArgs.source.name,
      'paywall_kind': isCoin ? 'coins' : 'subscription',
      if (isCoin) 'coins': config.value.planById(planId)?.coins ?? 0,
    };
  }

  Future<void> _purchase(
    String planId, {
    required String purchaseSource,
  }) async {
    if (isPurchasing.value) return;
    isPurchasing.value = true;
    final params = _purchaseParams(planId, purchaseSource);
    final clock = Stopwatch()..start();
    LogEventManager.logPaywallPurchaseStarted(params);
    try {
      final outcome = isCoin
          ? await RevenueCatService.purchaseCoinPack(planId)
          : await RevenueCatService.purchasePlan(planId);
      final result = {...params, 'duration_sec': clock.elapsed.inSeconds};
      switch (outcome.status) {
        case PurchaseStatus.success:
          final txId = outcome.transactionId ?? '';
          LogEventManager.logPaywallPurchaseSuccess({
            ...result,
            if (txId.isNotEmpty) 'transaction_id': txId,
          });
          _logCommonPurchaseSuccess(params);
          _leaveAfterPurchase();
        case PurchaseStatus.cancelled:
          LogEventManager.logPaywallPurchaseCancelled(result);
        case PurchaseStatus.failed:
          LogEventManager.logPaywallPurchaseFailed(
            result,
            reason: outcome.reason,
            errorMessage: outcome.errorMessage,
          );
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
        coins: config.value.planById(planId)?.coins ?? 0,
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
    );
  }

  void _leaveAfterPurchase() {
    if (routeArgs.source == PaywallFlowSource.inapp &&
        (Get.key.currentState?.canPop() ?? false)) {
      Get.back();
      return;
    }
    Get.offAllNamed(AppRoutes.home);
  }

  void onTermsTap() {
    LogEventManager.logEvent('paywall_terms_click');
    openExternalUrl(termsAndConditionsUrl);
  }

  void onPrivacyTap() {
    LogEventManager.logEvent('paywall_privacy_click');
    openExternalUrl(privacyPolicyUrl);
  }

  static const String _plansSheet = 'paywall_plans_sheet';

  void onViewAllTap() {
    LogEventManager.logEvent('paywall_view_all_plans_click');
    final viewAll = config.value.viewAll;
    if (!viewAll.enabled) return;

    final sheetPlans = viewAll.orderedPlans;
    var sheetSelected = viewAll.defaultSelectedPlan.trim().isNotEmpty
        ? viewAll.defaultSelectedPlan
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
            final footer = (selected?.footerText.trim().isNotEmpty ?? false)
                ? selected!.footerText
                : config.value.footerText;
            final cta = (selected?.ctaButtonText.trim().isNotEmpty ?? false)
                ? selected!.ctaButtonText
                : config.value.ctaButtonText;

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
                      final price = PaywallOfferText.planPrice(
                        plan,
                        offerFor(plan.planId),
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
                                            if (plan
                                                .planSubtitle
                                                .isNotEmpty) ...[
                                              SizedBox(height: 2.h),
                                              CommonText.text(
                                                title: plan.planSubtitle,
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
                                              if (plan
                                                  .pricingSubtext
                                                  .isNotEmpty) ...[
                                                SizedBox(width: 2.w),
                                                CommonText.text(
                                                  title: plan.pricingSubtext,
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
                    // Footer / button / links: only what RC gives.
                    if ((selected?.footerText.isNotEmpty == true
                            ? selected!.footerText
                            : footer)
                        .trim()
                        .isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      CommonText.text(
                        title: selected?.footerText.isNotEmpty == true
                            ? selected!.footerText
                            : footer,
                        fontSize: 11,
                        textColor: AppColors.blackColor.withValues(alpha: 0.55),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (cta.trim().isNotEmpty) ...[
                      SizedBox(height: 12.h),
                      CommonButton.primary(
                        title: cta,
                        onTap: () {
                          selectPlan(sheetSelected);
                          Get.back();
                          onContinueTap(purchaseSource: 'plans_sheet');
                        },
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
