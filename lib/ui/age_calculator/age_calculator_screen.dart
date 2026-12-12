import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/age_calculator/age_calculator_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/wheel_tap_item.dart';
import '../../utils/common_text.dart';

class AgeCalculatorScreen extends StatefulWidget {
  const AgeCalculatorScreen({super.key});

  @override
  State<AgeCalculatorScreen> createState() => _AgeCalculatorScreenState();
}

class _AgeCalculatorScreenState extends State<AgeCalculatorScreen>
    with ScreenAnalyticsMixin<AgeCalculatorScreen> {
  late final controller = Get.put(AgeCalculatorController());

  static const String _dobSheet = 'age_calculator_dob_sheet';

  @override
  String get analyticsScreenName => AnalyticsScreen.ageCalculator;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnAgeCalculatorBack,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── AppBar ──────────────────────────────────────────────
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                logBackClick();
                                ADService.showBackHomeButtonAd(
                                  buttonKey: ADLabelKey.btnAgeCalculatorBack,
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
                            SizedBox(width: 8.w),
                            Flexible(
                              child: CommonText.text(
                                title: AppStrings.ageCalculator,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                textColor: AppColors.blackColor,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),

                      // ── Current Date ────────────────────────────────────────
                      CommonText.text(
                        title: AppStrings.currentDate,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        textColor: AppColors.blackColor.withValues(alpha: 0.75),
                      ),
                      SizedBox(height: 8.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 13.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.reminderCardBg,
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 32.r,
                              height: 32.r,
                              decoration: BoxDecoration(
                                color: AppColors.primaryPink.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Icon(
                                Icons.calendar_today_rounded,
                                size: 16.r,
                                color: AppColors.primaryPink,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Flexible(
                              child: CommonText.text(
                                title: controller.formatDate(
                                  controller.currentDate,
                                ),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                textColor: AppColors.blackColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 18.h),

                      // ── Date of Birth ───────────────────────────────────────
                      CommonText.text(
                        title: AppStrings.dateOfBirth,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        textColor: AppColors.blackColor.withValues(alpha: 0.75),
                      ),
                      SizedBox(height: 8.h),
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(
                            AnalyticsScreen.ageCalculator,
                            'dob',
                          );
                          _showDobPicker(controller);
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 13.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.reminderCardBg,
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 32.r,
                                height: 32.r,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryPink.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16.r,
                                  color: AppColors.primaryPink,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Obx(
                                  () => CommonText.text(
                                    title: controller.formatDate(
                                      controller.dob.value,
                                    ),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    textColor: AppColors.blackColor,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.w),
                              CommonText.text(
                                title: AppStrings.changeArrow,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                textColor: AppColors.primaryPink,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 28.h),

                      // ── Calculate Age CTA ───────────────────────────────────
                      CommonButton.primary(
                        onTap: controller.calculateAge,
                        title: AppStrings.calculateAge,
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 0.h),
                child: const DynamicAdWidget(
                  adLabel: ADLabelKey.ageCalculatorBottomAd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDobPicker(AgeCalculatorController controller) async {
    const startYear = 1940;
    final endYear = DateTime.now().year;

    var tempDay = controller.dob.value.day;
    var tempMonth = controller.dob.value.month;
    var tempYear = controller.dob.value.year.clamp(startYear, endYear);

    final dayCtrl = FixedExtentScrollController(initialItem: tempDay - 1);
    final monthCtrl = FixedExtentScrollController(initialItem: tempMonth - 1);
    final yearCtrl = FixedExtentScrollController(
      initialItem: tempYear - startYear,
    );

    // A birth date can never be in the future: future days / months of the
    // current year are greyed out, and the wheels snap back to today.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final futureColor = AppColors.blackColor.withValues(alpha: 0.25);
    // While the year wheel rests on a future year, everything is future.
    bool isFutureMonth(int month) =>
        tempYear > today.year ||
        (tempYear == today.year && month > today.month);
    bool isFutureDay(int day) =>
        isFutureMonth(tempMonth) ||
        (tempYear == today.year && tempMonth == today.month && day > today.day);
    void snapToToday() {
      if (tempYear > today.year) {
        tempYear = today.year;
        yearCtrl.animateToItem(
          tempYear - startYear,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      if (tempYear != today.year) return;
      if (tempMonth > today.month) {
        tempMonth = today.month;
        monthCtrl.animateToItem(
          tempMonth - 1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      if (tempMonth == today.month && tempDay > today.day) {
        tempDay = today.day;
        dayCtrl.animateToItem(
          tempDay - 1,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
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
              SizedBox(height: 14.h),
              Stack(
                alignment: Alignment.center,
                children: [
                  // Side padding keeps long titles clear of the close button.
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 34.r),
                    child: Center(
                      child: CommonText.text(
                        title: AppStrings.selectDate,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.blackColor,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () {
                        LogEventManager.logClick(_dobSheet, 'close');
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
                ],
              ),
              SizedBox(height: 12.h),
              SizedBox(
                height: 210.h,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    IgnorePointer(
                      child: Container(
                        height: 44.h,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.primaryPink.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                    StatefulBuilder(
                      builder: (context, setSheetState) =>
                          NotificationListener<ScrollEndNotification>(
                            onNotification: (_) {
                              // Snap back once the user lets go of a wheel.
                              WidgetsBinding.instance.addPostFrameCallback(
                                (_) => snapToToday(),
                              );
                              return false;
                            },
                            child: Row(
                              children: [
                                Expanded(
                                  child: ListWheelScrollView.useDelegate(
                                    controller: dayCtrl,
                                    itemExtent: 44.h,
                                    physics: const FixedExtentScrollPhysics(),
                                    perspective: 0.003,
                                    onSelectedItemChanged: (i) =>
                                        setSheetState(() => tempDay = i + 1),
                                    childDelegate:
                                        ListWheelChildBuilderDelegate(
                                          childCount: 31,
                                          builder: (_, i) => WheelTapItem(
                                            controller: dayCtrl,
                                            index: i,
                                            child: Center(
                                              child: CommonText.text(
                                                title: '${i + 1}',
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                textColor: isFutureDay(i + 1)
                                                    ? futureColor
                                                    : AppColors.blackColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                                Expanded(
                                  child: ListWheelScrollView.useDelegate(
                                    controller: monthCtrl,
                                    itemExtent: 44.h,
                                    physics: const FixedExtentScrollPhysics(),
                                    perspective: 0.003,
                                    onSelectedItemChanged: (i) =>
                                        setSheetState(() => tempMonth = i + 1),
                                    childDelegate:
                                        ListWheelChildBuilderDelegate(
                                          childCount: 12,
                                          builder: (_, i) => WheelTapItem(
                                            controller: monthCtrl,
                                            index: i,
                                            // Localized month names stay on
                                            // one line in the 44.h slot.
                                            child: Center(
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 4.w,
                                                ),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: CommonText.text(
                                                    title:
                                                        AgeCalculatorController
                                                            .shortMonths[i],
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                    maxLines: 1,
                                                    textColor:
                                                        isFutureMonth(i + 1)
                                                        ? futureColor
                                                        : AppColors.blackColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                                Expanded(
                                  child: ListWheelScrollView.useDelegate(
                                    controller: yearCtrl,
                                    itemExtent: 44.h,
                                    physics: const FixedExtentScrollPhysics(),
                                    perspective: 0.003,
                                    onSelectedItemChanged: (i) => setSheetState(
                                      () => tempYear = startYear + i,
                                    ),
                                    childDelegate:
                                        ListWheelChildBuilderDelegate(
                                          // A few future years shown greyed
                                          // below the current one.
                                          childCount:
                                              endYear - startYear + 1 + 5,
                                          builder: (_, i) => WheelTapItem(
                                            controller: yearCtrl,
                                            index: i,
                                            child: Center(
                                              child: CommonText.text(
                                                title: '${startYear + i}',
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                                textColor:
                                                    startYear + i > endYear
                                                    ? futureColor
                                                    : AppColors.blackColor,
                                              ),
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ),
                  ],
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
    controller.updateDob(tempDay, tempMonth, tempYear);
  }
}
