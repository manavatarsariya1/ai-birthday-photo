import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../services/log_event_manager.dart';
import '../theme/app_colors.dart';
import '../constant/app_strings.dart';
import 'common_button.dart';
import 'common_text.dart';

enum RateUsSheetSource { settings, result, session, save, generation }

class RateUsSheet {
  RateUsSheet._();

  static Future<void> show({
    RateUsSheetSource source = RateUsSheetSource.settings,
    Future<void> Function(int stars)? onSubmitted,
    // Stars at or above this → "Rate App" (store); below → feedback.
    int highRatingThreshold = 4,
  }) async {
    // Own event too, to see in Firebase how many prompts come after a
    // generation (the shared rate_us_* events below stay as before).
    if (source == RateUsSheetSource.generation) {
      LogEventManager.logEvent('rate_us_generation_show');
    }
    switch (source) {
      case RateUsSheetSource.settings:
        LogEventManager.logSettingsRateUsSheetShow();
        break;
      case RateUsSheetSource.result:
        LogEventManager.logResultRateUsSheetShow();
        break;
      case RateUsSheetSource.session:
      case RateUsSheetSource.save:
      case RateUsSheetSource.generation:
        LogEventManager.logRateUsBottomSheetShow();
        break;
    }

    // Starts with no stars; the user must pick one before submitting.
    final rating = 0.obs;

    String ratingLabel(int r) {
      switch (r) {
        case 0:
          return 'Tap a star to rate';
        case 1:
          return '1.0 • Needs Work';
        case 2:
          return '2.0 • Could Be Better';
        case 3:
          return '3.0 • Good';
        case 4:
          return '4.0 • Really Like It!';
        default:
          return '5.0 • Absolutely Love It!';
      }
    }

    await Get.bottomSheet(
      BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.blackColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () {
                    _logClose(source);
                    Get.back();
                  },
                  child: Container(
                    width: 28.r,
                    height: 28.r,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPink.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      size: 16.r,
                      color: AppColors.primaryPink,
                    ),
                  ),
                ),
              ),
              const _RateUsCelebrationBadge(),
              SizedBox(height: 15.h),
              CommonText.text(
                title: 'enjoyingThisApp'.tr,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                textColor: AppColors.blackColor,
              ),
              SizedBox(height: 6.h),
              CommonText.text(
                title:
                    'Tap a star to your experience. Your love\nfuels magical celebration styles!',
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
                textColor: AppColors.blackColor.withValues(alpha: 0.55),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16.h),
              Obx(
                () => Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final filled = i < rating.value;
                    return GestureDetector(
                      onTap: () {
                        rating.value = i + 1;
                        _logStarSelect(source, rating.value);
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 5.w),
                        child: Icon(
                          Icons.star_rounded,
                          size: 34.r,
                          color: filled
                              ? const Color(0xFFF5A623)
                              : AppColors.blackColor.withValues(alpha: 0.15),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              SizedBox(height: 12.h),
              Obx(
                () => Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryPink.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(9999.r),
                  ),
                  child: CommonText.text(
                    title: ratingLabel(rating.value),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    textColor: AppColors.primaryPink,
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Obx(
                () => CommonButton.primary(
                  // Disabled until at least one star is selected.
                  isEnabled: rating.value > 0,
                  gradient: AppColors.primaryGradient,
                  disabledGradient: LinearGradient(
                    colors: [
                      AppColors.primaryPink.withValues(alpha: 0.45),
                      AppColors.primaryOrange.withValues(alpha: 0.45),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  disabledTextColor: AppColors.whiteColor,
                  onTap: () async {
                    final stars = rating.value;
                    if (stars == 0) return;
                    _logSubmit(source, stars);
                    Get.back();
                    // No toast here: low ratings get their "thanks" toast
                    // after the feedback is actually sent; high ratings go
                    // to the store.
                    await onSubmitted?.call(stars);
                  },
                  // 1–3★ → Submit Feedback, 4–5★ → Rate App.
                  title: rating.value > 0 && rating.value < highRatingThreshold
                      ? AppStrings.submitFeedback
                      : AppStrings.rateApp,
                ),
              ),
              SizedBox(height: 10.h),
              GestureDetector(
                onTap: () {
                  _logClose(source);
                  Get.back();
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 6.h,
                    horizontal: 16.w,
                  ),
                  child: CommonText.text(
                    title: AppStrings.cancel,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    textColor: AppColors.blackColor.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: AppColors.transparentColor,
      barrierColor: AppColors.blackColor.withValues(alpha: 0.25),
    );
  }

  static void _logClose(RateUsSheetSource source) {
    switch (source) {
      case RateUsSheetSource.settings:
        LogEventManager.logSettingsRateUsCloseClick();
        break;
      case RateUsSheetSource.result:
        LogEventManager.logResultRateUsCloseClick();
        break;
      case RateUsSheetSource.session:
      case RateUsSheetSource.save:
      case RateUsSheetSource.generation:
        LogEventManager.logRateUsCloseClick();
        break;
    }
  }

  static void _logStarSelect(RateUsSheetSource source, int stars) {
    switch (source) {
      case RateUsSheetSource.settings:
        LogEventManager.logSettingsRateUsStarSelect(starCount: stars);
        break;
      case RateUsSheetSource.result:
        LogEventManager.logResultRateUsStarSelect(starCount: stars);
        break;
      case RateUsSheetSource.session:
      case RateUsSheetSource.save:
      case RateUsSheetSource.generation:
        LogEventManager.logRateUsStarSelect(starCount: stars);
        break;
    }
  }

  static void _logSubmit(RateUsSheetSource source, int stars) {
    switch (source) {
      case RateUsSheetSource.settings:
        LogEventManager.logSettingsRateUsSubmitClick(starCount: stars);
        break;
      case RateUsSheetSource.result:
        LogEventManager.logResultRateUsSubmitClick(starCount: stars);
        break;
      case RateUsSheetSource.session:
      case RateUsSheetSource.save:
      case RateUsSheetSource.generation:
        LogEventManager.logRateUsSubmitClick(starCount: stars);
        break;
    }
  }
}

class _RateUsCelebrationBadge extends StatelessWidget {
  const _RateUsCelebrationBadge();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 108.r,
      height: 92.r,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 70.r,
            height: 70.r,
            padding: EdgeInsets.all(6.r),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF0EDFF),
                  Color(0xFFFFFFFF),
                  Color(0xFFFFF0F8),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryPink.withValues(alpha: 0.22),
                  blurRadius: 18.r,
                  spreadRadius: 1.r,
                  offset: Offset(0, 4.h),
                ),
                BoxShadow(
                  color: const Color(0xFF9B6EB9).withValues(alpha: 0.14),
                  blurRadius: 10.r,
                  offset: Offset(0, 3.h),
                ),
              ],
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGradient,
              ),
              child: Icon(
                Icons.cake_rounded,
                size: 28.r,
                color: AppColors.whiteColor,
              ),
            ),
          ),
          Positioned(
            left: 6.r,
            top: 4.r,
            child: Icon(
              Icons.auto_awesome,
              size: 17.r,
              color: AppColors.primaryPink,
            ),
          ),
          Positioned(
            bottom: 4.r,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(9999.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryPink.withValues(alpha: 0.18),
                    blurRadius: 10.r,
                    offset: Offset(0, 3.h),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  3,
                  (_) => Padding(
                    padding: EdgeInsets.symmetric(horizontal: 1.5.w),
                    child: Icon(
                      Icons.star_rounded,
                      size: 11.r,
                      color: const Color(0xFFFFA000),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 6.r,
            bottom: 4.r,
            child: Icon(
              Icons.celebration_rounded,
              size: 18.r,
              color: const Color(0xFFF6449E),
            ),
          ),
        ],
      ),
    );
  }
}
