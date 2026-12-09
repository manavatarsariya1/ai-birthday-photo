import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:lottie/lottie.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../controllers/language/language_controller.dart';
import '../../data/models/language_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/double_back_to_exit.dart';
import '../../utils/common_text.dart';
import '../../utils/status_bar_color.dart';

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen>
    with ScreenAnalyticsMixin<LanguageScreen> {
  late final controller = Get.put(LanguageController());

  @override
  String get analyticsScreenName => controller.isFirstTimeFlow
      ? AnalyticsScreen.firstTimeLanguage
      : AnalyticsScreen.settingsLanguage;

  @override
  Widget build(BuildContext context) {
    final fromSettings =
        Get.arguments is Map && Get.arguments['fromSettings'] == true;
    return StatusBarColor(
      color: AppColors.backgroundColor,
      child: DoubleBackToExit(
        enabled: !fromSettings,
        child: Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 16.h),
                // ── Header: Choose Your Language + Done Pill ────────
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: SizedBox(
                    height: 38.h,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Header row is a fixed 38.h; longer titles (fr/fil
                        // "Choisissez Votre Langue") shrink to one line
                        // instead of wrapping out of the box.
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: RichText(
                              maxLines: 1,
                              text: TextSpan(
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.blackColor,
                                ),
                                children: [
                                  TextSpan(text: AppStrings.chooseYour),
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.baseline,
                                    baseline: TextBaseline.alphabetic,
                                    child: ShaderMask(
                                      shaderCallback: (bounds) => AppColors
                                          .primaryGradient
                                          .createShader(
                                            Rect.fromLTWH(
                                              0,
                                              0,
                                              bounds.width,
                                              bounds.height,
                                            ),
                                          ),
                                      child: CommonText.text(
                                        title: AppStrings.language,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        textColor: AppColors.whiteColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Obx(() {
                          if (!controller.showConfirmButton) {
                            return const SizedBox.shrink();
                          }
                          final isEnabled = controller.isConfirmEnabled;
                          final isIcon = controller.confirmButtonType == 'icon';
                          return Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              GestureDetector(
                                onTap: isEnabled ? controller.onDoneTap : null,
                                child: Opacity(
                                  opacity: isEnabled ? 1.0 : 0.4,
                                  child: isIcon
                                      ? Container(
                                          width: 36.r,
                                          height: 36.r,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: AppColors.primaryGradient,
                                          ),
                                          child: Icon(
                                            Icons.check_rounded,
                                            size: 20.r,
                                            color: AppColors.whiteColor,
                                          ),
                                        )
                                      : Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 18.w,
                                            vertical: 8.h,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: AppColors.primaryGradient,
                                            borderRadius: BorderRadius.circular(
                                              24.r,
                                            ),
                                          ),
                                          child: CommonText.text(
                                            title: AppStrings.done,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            textColor: AppColors.whiteColor,
                                          ),
                                        ),
                                ),
                              ),
                              if (controller.showConfirmHand)
                                Positioned(
                                  right: -12.w,
                                  bottom: -24.h,
                                  child: IgnorePointer(
                                    child: ColorFiltered(
                                      colorFilter: const ColorFilter.mode(
                                        AppColors.blackColor,
                                        BlendMode.srcIn,
                                      ),
                                      child: Lottie.asset(
                                        AppAssets.handTapLottie,
                                        width: 56.r,
                                        height: 56.r,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                // ── Language List (10 languages) ────────────────────
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(20.w, 4.h, 20.w, 24.h),
                    physics: const ClampingScrollPhysics(),
                    itemCount: controller.languages.length,
                    separatorBuilder: (_, _) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final item = controller.languages[index];
                      return Obx(() {
                        final isSelected =
                            controller.selectedCode.value == item.code;
                        return _LanguageTile(
                          item: item,
                          isSelected: isSelected,
                          showHand: index == 0 && controller.showItemHand,
                          onTap: () => controller.selectLanguage(item.code),
                        );
                      });
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 3.h),
                  child: Obx(
                    () => DynamicAdWidget(
                      key: ValueKey(
                        'lang_ad_${fromSettings}_${controller.adRefreshTick.value}',
                      ),
                      adLabel: fromSettings
                          ? ADLabelKey.settingLanguage
                          : ADLabelKey.languageScreen,
                      nativeSurface: NativeAdSurface.softPink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  final LanguageModel item;
  final bool isSelected;
  final bool showHand;
  final VoidCallback onTap;

  const _LanguageTile({
    required this.item,
    required this.isSelected,
    this.showHand = false,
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
              blurRadius: 10.r,
              offset: Offset(0, 3.h),
            ),
          ],
        ),
        padding: EdgeInsets.all(isSelected ? 1.5.r : 0),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(14.5.r),
          ),
          child: Row(
            children: [
              // Flag circle
              Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: AppColors.backgroundColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: CommonText.text(title: item.flagEmoji, fontSize: 22),
              ),
              SizedBox(width: 14.w),

              // Language name & subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CommonText.text(
                      title: item.name,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      textColor: AppColors.blackColor,
                    ),
                    SizedBox(height: 2.h),
                    CommonText.text(
                      title: item.subtitle,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      textColor: AppColors.blackColor.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),

              SizedBox(width: 10.w),

              // Radio indicator
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 22.r,
                    height: 22.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: isSelected ? AppColors.primaryGradient : null,
                      border: isSelected
                          ? null
                          : Border.all(
                              color: AppColors.borderColor,
                              width: 1.5.r,
                            ),
                    ),
                    child: isSelected
                        ? Icon(
                            Icons.check,
                            size: 14.r,
                            color: AppColors.whiteColor,
                          )
                        : null,
                  ),
                  if (showHand)
                    Positioned(
                      right: -22.r,
                      bottom: -24.r,
                      child: IgnorePointer(
                        child: ColorFiltered(
                          colorFilter: const ColorFilter.mode(
                            AppColors.blackColor,
                            BlendMode.srcIn,
                          ),
                          child: Lottie.asset(
                            AppAssets.handTapLottie,
                            width: 48.r,
                            height: 48.r,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
