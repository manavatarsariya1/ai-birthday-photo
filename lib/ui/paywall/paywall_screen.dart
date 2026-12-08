import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/paywall/paywall_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/revenue_cat_service.dart';
import '../../data/models/paywall_config_model.dart';
import '../../data/models/paywall_plan_model.dart';
import '../../constant/app_assets.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/status_bar_color.dart';

class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen>
    with ScreenAnalyticsMixin<PaywallScreen> {
  final ScrollController _carouselController = ScrollController();
  Timer? _autoScrollTimer;
  bool _isCarouselPaused = false;

  /// Created on first read — the mixin's view event reads it from
  /// super.initState(), so it must exist before that.
  late final PaywallController _controller = _createController();

  PaywallController _createController() {
    if (Get.isRegistered<PaywallController>()) {
      Get.delete<PaywallController>(force: true);
    }
    return Get.put(PaywallController());
  }

  @override
  String get analyticsScreenName => _controller.isCoin
      ? AnalyticsScreen.coinPaywall
      : AnalyticsScreen.paywall;

  @override
  Map<String, dynamic>? get analyticsViewParams => _controller.isCoin
      ? {
          'paywall_id': _controller.config.value.paywallId,
          'rc_key': _controller.rcKey,
          'entry': _controller.routeArgs.entry.isNotEmpty
              ? _controller.routeArgs.entry
              : 'unknown',
          'coin_balance': _controller.coinBalance,
          'plan_count': _controller.rcPlans.length,
        }
      : {
          'paywall_id': _controller.config.value.paywallId,
          'rc_key': _controller.rcKey,
          'flow_source': _controller.routeArgs.source.name,
        };

  @override
  void initState() {
    super.initState();
    // Pull latest RC in case console was updated after app start.
    unawaited(_controller.reloadFromRemote());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
        if (!_isCarouselPaused && _carouselController.hasClients) {
          _carouselController.jumpTo(_carouselController.offset + 0.65);
        }
      });
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _carouselController.dispose();
    if (Get.isRegistered<PaywallController>()) {
      Get.delete<PaywallController>(force: true);
    }
    super.dispose();
  }

  /// Restore | Terms | Privacy — only the links RC gives text for.
  List<Widget> _buildFooterLinks(PaywallConfig cfg) {
    final links = <_FooterLink>[
      if (cfg.restoreText.isNotEmpty)
        _FooterLink(title: cfg.restoreText, onTap: _controller.onRestoreTap),
      if (cfg.termsText.isNotEmpty)
        _FooterLink(title: cfg.termsText, onTap: _controller.onTermsTap),
      if (cfg.privacyText.isNotEmpty)
        _FooterLink(title: cfg.privacyText, onTap: _controller.onPrivacyTap),
    ];
    if (links.isEmpty) return const [];
    return [
      SizedBox(height: 12.h),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < links.length; i++) ...[
            if (i > 0) _FooterDivider(),
            Flexible(child: links[i]),
          ],
        ],
      ),
    ];
  }

  List<Widget> _buildBenefitRows(List<String> benefits) {
    final rows = <Widget>[];
    for (var i = 0; i < benefits.length; i += 2) {
      if (i > 0) rows.add(SizedBox(height: 16.h));
      final left = benefits[i];
      final right = i + 1 < benefits.length ? benefits[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(child: _FeatureItem(text: left)),
            SizedBox(width: 10.w),
            Expanded(
              child: right != null
                  ? _FeatureItem(text: right)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return StatusBarColor(
      color: AppColors.backgroundColor,
      child: PopScope(
        // Never pop directly: system back goes through the controller, which
        // only closes once the close button is visible (same flow as tapping
        // it — offer dialog, close ad, next screen).
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          controller.onSystemBack();
        },
        child: Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
            child: Obx(() {
              // Rebuild when RevenueCat offerings / selection / close visibility change.
              final _ = RevenueCatService.packagesByPlanId.length;
              final _ = RevenueCatService.coinProductsById.length;
              final cfg = controller.config.value;
              final plans = controller.plans;
              final isCoin = controller.isCoin;
              // Coin paywall: image/video carousel from its RC config, but no
              // benefits block.
              final carousel = controller.carouselItems;
              final benefits = isCoin ? const <String>[] : controller.features;
              final showClose = controller.isCloseVisible.value;

              return Column(
                children: [
                  // ── Scrollable top only (header / carousel / benefits)
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Column(
                        children: [
                          SizedBox(height: 8.h),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (showClose)
                                  GestureDetector(
                                    onTap: controller.onCloseTap,
                                    child: Container(
                                      width: 28.r,
                                      height: 28.r,
                                      decoration: BoxDecoration(
                                        color: AppColors.blackColor.withValues(
                                          alpha: 0.06,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.close,
                                        size: 16.r,
                                        color: AppColors.blackColor.withValues(
                                          alpha: 0.7,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  SizedBox(width: 28.r, height: 28.r),
                                if (cfg.restoreText.isNotEmpty)
                                  Flexible(
                                    child: GestureDetector(
                                      onTap: controller.onRestoreTap,
                                      behavior: HitTestBehavior.opaque,
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4.w,
                                          vertical: 4.h,
                                        ),
                                        child: CommonText.text(
                                          title: cfg.restoreText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          textColor: AppColors.blackColor
                                              .withValues(alpha: 0.55),
                                          textAlign: TextAlign.end,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          // Coin image only when the coin RC gives no carousel.
                          if (isCoin && carousel.isEmpty) ...[
                            SizedBox(height: 24.h),
                            Image.asset(
                              AppAssets.imgInsufficientCoins,
                              height: 150.h,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ],
                          if (cfg.screenTitle.isNotEmpty) ...[
                            SizedBox(height: 8.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 24.w),
                              child: CommonText.text(
                                title: cfg.screenTitle,
                                fontSize: 23,
                                fontWeight: FontWeight.w700,
                                textColor: AppColors.blackColor,
                                textAlign: TextAlign.center,
                                maxLines: 3,
                              ),
                            ),
                          ],
                          if (cfg.screenSubtitle.isNotEmpty) ...[
                            SizedBox(height: 4.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 36.w),
                              child: CommonText.text(
                                title: cfg.screenSubtitle,
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                textColor: AppColors.blackColor.withValues(
                                  alpha: 0.55,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 3,
                              ),
                            ),
                          ],
                          SizedBox(height: 12.h),
                          if (carousel.isNotEmpty)
                            Listener(
                              onPointerDown: (_) => _isCarouselPaused = true,
                              onPointerUp: (_) => _isCarouselPaused = false,
                              onPointerCancel: (_) => _isCarouselPaused = false,
                              child: SizedBox(
                                height: 142.h,
                                child: ListView.separated(
                                  controller: _carouselController,
                                  scrollDirection: Axis.horizontal,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16.w,
                                  ),
                                  physics: const ClampingScrollPhysics(),
                                  itemBuilder: (context, index) {
                                    return _CarouselCard(
                                      item: carousel[index % carousel.length],
                                    );
                                  },
                                  separatorBuilder: (_, _) =>
                                      SizedBox(width: 10.w),
                                  itemCount: 100000,
                                ),
                              ),
                            ),
                          SizedBox(height: 12.h),
                          if (benefits.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 20.w),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16.w,
                                  vertical: 14.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.whiteColor,
                                  borderRadius: BorderRadius.circular(16.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.blackColor.withValues(
                                        alpha: 0.04,
                                      ),
                                      blurRadius: 10.r,
                                      offset: Offset(0, 3.h),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: _buildBenefitRows(benefits),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  // ── Fixed: plans + footer + CTA + view all + links ─
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 8.h),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Plans come from RevenueCat (placement offering).
                        if (plans.isEmpty && controller.isLoadingPlans.value)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 24.h),
                            child: SizedBox(
                              width: 28.r,
                              height: 28.r,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.primaryPink,
                              ),
                            ),
                          ),
                        ...plans.map((plan) {
                          return Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: Obx(() {
                              final isSelected =
                                  controller.selectedPlanId.value == plan.id;
                              return _PlanCard(
                                plan: plan,
                                isSelected: isSelected,
                                onTap: () => controller.selectPlan(plan.id),
                              );
                            }),
                          );
                        }),
                        // Selected plan's subtitle (trial / intro aware),
                        // just above Continue. Empty → nothing.
                        Obx(() {
                          final subtitle = controller.selectedSubtitleText;
                          if (subtitle.isEmpty || plans.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: EdgeInsets.only(top: 2.h, bottom: 6.h),
                            child: CommonText.text(
                              title: subtitle,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              textColor: AppColors.blackColor.withValues(
                                alpha: 0.7,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                            ),
                          );
                        }),
                        // Continue only when RC gives plans and a button text.
                        Obx(() {
                          final cta = controller.selectedCtaText.trim();
                          if (cta.isEmpty || plans.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          return CommonButton.primary(
                            onTap: controller.onContinueTap,
                            title: cta,
                            height: 48.h,
                          );
                        }),
                        if (cfg.viewAll.enabled &&
                            cfg.viewAll.buttonText.isNotEmpty &&
                            controller.viewAllPlans.isNotEmpty) ...[
                          SizedBox(height: 6.h),
                          GestureDetector(
                            onTap: controller.onViewAllTap,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 2.h),
                              child: CommonText.text(
                                title: cfg.viewAll.buttonText,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                textColor: AppColors.primaryPink,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                        // Footer text below View all (below Continue when
                        // there is no View all). Empty → nothing.
                        Obx(() {
                          final footer = controller.selectedFooterText.trim();
                          if (footer.isEmpty) return const SizedBox.shrink();
                          return Padding(
                            padding: EdgeInsets.only(top: 6.h),
                            child: CommonText.text(
                              title: footer,
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              textColor: AppColors.blackColor.withValues(
                                alpha: 0.55,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 2,
                            ),
                          );
                        }),
                        ..._buildFooterLinks(cfg),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _CarouselCard extends StatelessWidget {
  final PaywallCarouselModel item;

  const _CarouselCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 102.w,
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.blackColor.withValues(alpha: 0.05),
            blurRadius: 8.r,
            offset: Offset(0, 2.h),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  // RC `image_path` may be a URL or an app asset path.
                  child: item.imagePath.startsWith('http')
                      ? Image.network(
                          item.imagePath,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const ColoredBox(color: AppColors.reminderCardBg),
                        )
                      : Image.asset(
                          item.imagePath,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                if (item.isVideo)
                  Container(
                    width: 28.r,
                    height: 28.r,
                    decoration: BoxDecoration(
                      color: AppColors.blackColor.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 18.r,
                      color: AppColors.whiteColor,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: 5.h),
          CommonText.text(
            title: item.title,
            fontSize: 10,
            fontWeight: FontWeight.w500,
            textColor: AppColors.blackColor.withValues(alpha: 0.8),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: 2.h),
        ],
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final String text;

  const _FeatureItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 20.r,
          height: 20.r,
          decoration: const BoxDecoration(
            gradient: AppColors.primaryGradient,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check, size: 12.r, color: AppColors.whiteColor),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: CommonText.text(
            title: text,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            textColor: AppColors.blackColor.withValues(alpha: 0.85),
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  final PaywallPlanModel plan;
  final bool isSelected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: isSelected ? AppColors.primaryGradient : null,
          color: isSelected ? null : AppColors.whiteColor,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.blackColor.withValues(alpha: 0.04),
              blurRadius: 8.r,
              offset: Offset(0, 2.h),
            ),
          ],
        ),
        padding: EdgeInsets.all(1.5.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.backgroundColor
                : AppColors.whiteColor,
            borderRadius: BorderRadius.circular(14.5.r),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CommonText.text(
                      title: plan.title,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      textColor: AppColors.blackColor,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 3.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        CommonText.text(
                          title: plan.price,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor,
                          maxLines: 1,
                        ),
                        if (plan.period.isNotEmpty) ...[
                          SizedBox(width: 4.w),
                          Flexible(
                            child: CommonText.text(
                              title: plan.period,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              textColor: AppColors.blackColor.withValues(
                                alpha: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              // Width cap + scaleDown: long credits/badge text (RC or
              // translated) can't squeeze the title column or overflow.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 130.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (plan.credits.isNotEmpty)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: CommonText.text(
                          title: plan.credits,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          textColor: AppColors.blackColor,
                          maxLines: 1,
                        ),
                      ),
                    if (plan.discountBadge != null) ...[
                      SizedBox(height: 4.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: CommonText.text(
                            title: plan.discountBadge!,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            textColor: AppColors.whiteColor,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 12.w),
              Container(
                width: 20.r,
                height: 20.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.primaryPink
                        : AppColors.borderColor,
                    width: 1.5.r,
                  ),
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? Container(
                        width: 11.r,
                        height: 11.r,
                        decoration: const BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          shape: BoxShape.circle,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _FooterLink({required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // Scale down (not wrap) so long translations keep the row on one line.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: CommonText.text(
          title: title,
          fontSize: 11,
          fontWeight: FontWeight.w400,
          textColor: AppColors.primaryPink,
          decoration: TextDecoration.underline,
          maxLines: 1,
        ),
      ),
    );
  }
}

class _FooterDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 8.w),
      child: CommonText.text(
        title: '|',
        fontSize: 11,
        textColor: AppColors.blackColor.withValues(alpha: 0.35),
      ),
    );
  }
}
