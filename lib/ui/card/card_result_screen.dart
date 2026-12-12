import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../controllers/card/card_creation_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_button.dart';
import '../../utils/common_svg_image.dart';
import '../../utils/common_text.dart';
import '../../utils/share_helper.dart';
import '../../utils/share_texts.dart';
import '../result/report_problem_screen.dart';

class CardResultScreen extends StatefulWidget {
  const CardResultScreen({super.key});

  @override
  State<CardResultScreen> createState() => _CardResultScreenState();
}

class _CardResultScreenState extends State<CardResultScreen>
    with ScreenAnalyticsMixin<CardResultScreen> {
  bool? _liked;
  late final controller = Get.find<CardCreationController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.cardResult;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.flowButton('card', 'result_back'),
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 16.h),
            child: Column(
              children: [
                // ── AppBar ──────────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        logBackClick();
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.flowButton(
                            'card',
                            'result_back',
                          ),
                          onProceed: () => Get.back(),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(6.r),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20.r,
                          color: AppColors.blackColor,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            LogEventManager.logClick(
                              AnalyticsScreen.cardResult,
                              'report',
                            );
                            Get.to(() => const ReportProblemScreen());
                          },
                          child: Padding(
                            padding: EdgeInsets.all(6.r),
                            child: CommonSvgImage(
                              imagePath: AppAssets.icReport,
                              width: 19.r,
                              height: 19.r,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        GestureDetector(
                          onTap: () {
                            LogEventManager.logClick(
                              AnalyticsScreen.cardResult,
                              'home',
                            );
                            ADService.showBackHomeButtonAd(
                              buttonKey: ADLabelKey.flowButton(
                                'card',
                                'result_home',
                              ),
                              onProceed: () => Get.until(
                                (route) =>
                                    route.settings.name == AppRoutes.home ||
                                    route.isFirst,
                              ),
                            );
                          },
                          child: Padding(
                            padding: EdgeInsets.all(6.r),
                            child: CommonSvgImage(
                              imagePath: AppAssets.icHome,
                              width: 19.r,
                              height: 19.r,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 8.h),

                CommonText.text(
                  title: 'yourBirthdayCardIsReady'.tr,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  textColor: AppColors.blackColor,
                ),
                SizedBox(height: 2.h),
                CommonText.text(
                  title: 'doYouWantToChangeAnything'.tr,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.55),
                ),
                SizedBox(height: 14.h),

                // ── Card Preview ────────────────────────────────────────
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        controller.templateImageUrl.value.startsWith('http')
                            ? Image.network(
                                controller.templateImageUrl.value,
                                fit: BoxFit.cover,
                              )
                            : Image.asset(
                                AppAssets.templatesSample,
                                fit: BoxFit.cover,
                              ),

                        // Top-left: View, Like, Dislike
                        Positioned(
                          left: 10.w,
                          top: 10.h,
                          child: Column(
                            children: [
                              _ActionCircle(
                                icon: Icons.visibility_outlined,
                                onTap: () {
                                  LogEventManager.logClick(
                                    AnalyticsScreen.cardResult,
                                    'full_preview',
                                  );
                                  Get.toNamed(AppRoutes.cardFullPreview);
                                },
                              ),
                              SizedBox(height: 8.h),
                              _ActionCircle(
                                icon: Icons.thumb_up_alt_outlined,
                                isActive: _liked == true,
                                onTap: () {
                                  LogEventManager.logClick(
                                    AnalyticsScreen.cardResult,
                                    'like',
                                  );
                                  setState(() => _liked = true);
                                },
                              ),
                              SizedBox(height: 8.h),
                              _ActionCircle(
                                icon: Icons.thumb_down_alt_outlined,
                                isActive: _liked == false,
                                onTap: () {
                                  LogEventManager.logClick(
                                    AnalyticsScreen.cardResult,
                                    'dislike',
                                  );
                                  setState(() => _liked = false);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 14.h),

                // ── Save Card + Regenerate & Share ──────────────────────
                CommonButton.primary(
                  onTap: () {
                    LogEventManager.logClick(
                      AnalyticsScreen.cardResult,
                      'save',
                    );
                    AppToast.showSuccess('cardSavedTitle'.tr);
                  },
                  title: 'saveCard'.tr,
                ),
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => ADService.showActionAd(
                          adLabel: ADLabelKey.cardRegenerateButton,
                          onProceed: controller.generateCard,
                        ),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPink.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(9999.r),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CommonSvgImage(
                                imagePath: AppAssets.icRegenerate,
                                width: 18.r,
                                height: 18.r,
                              ),
                              SizedBox(width: 6.w),
                              CommonText.text(
                                title: 'regenerate'.tr,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                textColor: AppColors.blackColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          if (ShareHelper.isSharing) return;
                          LogEventManager.logClick(
                            AnalyticsScreen.cardResult,
                            'share',
                          );
                          // Card image + card message + the app link.
                          ShareHelper.shareNetworkMedia(
                            url: controller.templateImageUrl.value,
                            isVideo: false,
                            text: ShareTexts.card,
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPink.withValues(
                              alpha: 0.08,
                            ),
                            borderRadius: BorderRadius.circular(9999.r),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.ios_share_rounded,
                                size: 18.r,
                                color: AppColors.blackColor,
                              ),
                              SizedBox(width: 6.w),
                              CommonText.text(
                                title: 'share'.tr,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                textColor: AppColors.blackColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                DynamicAdWidget(adLabel: ADLabelKey.cardResultScreen),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionCircle extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;

  const _ActionCircle({
    required this.icon,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34.r,
        height: 34.r,
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryPink
              : AppColors.blackColor.withValues(alpha: 0.45),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 17.r, color: AppColors.whiteColor),
      ),
    );
  }
}
