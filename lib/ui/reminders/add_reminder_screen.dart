import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/reminders/reminders_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_switch.dart';
import '../../utils/common_text.dart';
import '../../utils/reminder_l10n.dart';
import 'reminder_pickers.dart';

class AddReminderScreen extends StatefulWidget {
  const AddReminderScreen({super.key});

  @override
  State<AddReminderScreen> createState() => _AddReminderScreenState();
}

class _AddReminderScreenState extends State<AddReminderScreen>
    with ScreenAnalyticsMixin<AddReminderScreen> {
  late final controller = Get.find<RemindersController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.addReminder;

  void _goBack() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (Get.key.currentState?.canPop() ?? false) {
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnReminderAddEditBack,
      onBack: _goBack,
      // Leaving the screen clears the "Please enter full name" error.
      onPopped: () {
        FocusManager.instance.primaryFocus?.unfocus();
        controller.clearFormErrors();
      },
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── AppBar ────────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        logBackClick();
                        FocusManager.instance.primaryFocus?.unfocus();
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.btnReminderAddEditBack,
                          onProceed: _goBack,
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
                        title: controller.isEditing
                            ? AppStrings.editReminder
                            : AppStrings.addReminder,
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

              // ── Scrollable Form ───────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 24.h),
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    children: [
                      // Avatar Photo Picker
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(
                            AnalyticsScreen.addReminder,
                            'photo',
                          );
                          controller.pickPhoto();
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Obx(() {
                              final path = controller.selectedPhotoPath.value;
                              return Container(
                                width: 84.r,
                                height: 84.r,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryPink.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                  image: path.isNotEmpty
                                      ? DecorationImage(
                                          image: FileImage(File(path)),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: path.isEmpty
                                    ? Icon(
                                        Icons.add_a_photo_outlined,
                                        size: 30.r,
                                        color: AppColors.primaryPink,
                                      )
                                    : null,
                              );
                            }),
                            Positioned(
                              right: -2.r,
                              bottom: -2.r,
                              child: Container(
                                width: 28.r,
                                height: 28.r,
                                decoration: const BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  size: 15.r,
                                  color: AppColors.whiteColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: CommonText.text(
                              title: AppStrings.addPhoto,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              textColor: AppColors.blackColor,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Flexible(
                            child: CommonText.text(
                              title: AppStrings.optionalSuffix,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              textColor: AppColors.blackColor.withValues(
                                alpha: 0.55,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 2.h),
                      CommonText.text(
                        title: AppStrings.usedForCelebrationCards,
                        textAlign: TextAlign.center,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        textColor: AppColors.blackColor.withValues(alpha: 0.45),
                      ),
                      SizedBox(height: 18.h),

                      // ── Card 1: Name, Occasion, Relationship ──────────
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _FieldLabel(AppStrings.fullName),
                            SizedBox(height: 8.h),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.whiteColor,
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              child: TextField(
                                controller: controller.nameController,
                                focusNode: controller.nameFocusNode,
                                inputFormatters: [
                                  FilteringTextInputFormatter.deny(
                                    RegExp(r'^\s+'),
                                  ),
                                  LengthLimitingTextInputFormatter(30),
                                ],
                                onChanged: (_) {
                                  if (controller
                                      .nameErrorText
                                      .value
                                      .isNotEmpty) {
                                    controller.nameErrorText.value = '';
                                  }
                                },
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.blackColor,
                                ),
                                decoration: InputDecoration(
                                  hintText: AppStrings.nameHintSophia,
                                  hintStyle: TextStyle(
                                    fontSize: 14.sp,
                                    color: AppColors.blackColor.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                    size: 20.r,
                                    color: AppColors.blackColor.withValues(
                                      alpha: 0.55,
                                    ),
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 14.h,
                                  ),
                                ),
                              ),
                            ),
                            Obx(() {
                              if (controller.nameErrorText.value.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: EdgeInsets.only(top: 6.h),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      size: 14.r,
                                      color: AppColors.errorColor,
                                    ),
                                    SizedBox(width: 4.w),
                                    Flexible(
                                      child: CommonText.text(
                                        title: controller.nameErrorText.value,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        textColor: AppColors.errorColor,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            SizedBox(height: 16.h),
                            _FieldLabel(AppStrings.occasion),
                            SizedBox(height: 8.h),
                            SizedBox(
                              height: 36.h,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                physics: const ClampingScrollPhysics(),
                                itemCount: RemindersController.occasions.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(width: 8.w),
                                itemBuilder: (itemContext, index) {
                                  final item =
                                      RemindersController.occasions[index];
                                  return Obx(() {
                                    final isSelected =
                                        controller.selectedOccasion.value ==
                                        item;
                                    return Builder(
                                      builder: (chipContext) => _ChoiceChip(
                                        label: ReminderL10n.occasion(item),
                                        isSelected: isSelected,
                                        onTap: () {
                                          LogEventManager.logClick(
                                            AnalyticsScreen.addReminder,
                                            'occasion_chip',
                                            {'occasion': item},
                                          );
                                          controller.selectedOccasion.value =
                                              item;
                                          controller.clampBirthDateToToday();
                                          _scrollChipIntoView(chipContext);
                                        },
                                      ),
                                    );
                                  });
                                },
                              ),
                            ),
                            SizedBox(height: 16.h),
                            _FieldLabel(AppStrings.relationship),
                            SizedBox(height: 8.h),
                            SizedBox(
                              height: 36.h,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                physics: const ClampingScrollPhysics(),
                                itemCount:
                                    RemindersController.relationships.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(width: 8.w),
                                itemBuilder: (itemContext, index) {
                                  final item =
                                      RemindersController.relationships[index];
                                  return Obx(() {
                                    final isSelected =
                                        controller.selectedRelationship.value ==
                                        item;
                                    return Builder(
                                      builder: (chipContext) => _ChoiceChip(
                                        label: ReminderL10n.relationship(item),
                                        isSelected: isSelected,
                                        onTap: () {
                                          LogEventManager.logClick(
                                            AnalyticsScreen.addReminder,
                                            'relationship_chip',
                                            {'relationship': item},
                                          );
                                          controller
                                                  .selectedRelationship
                                                  .value =
                                              item;
                                          _scrollChipIntoView(chipContext);
                                        },
                                      ),
                                    );
                                  });
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),

                      // ── Card 2: Date, Year, Repeat (text per occasion) ─
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Obx(
                              () => _FieldLabel(
                                ReminderL10n.dateLabel(
                                  controller.selectedOccasion.value,
                                ),
                              ),
                            ),
                            SizedBox(height: 8.h),
                            GestureDetector(
                              onTap: () {
                                LogEventManager.logClick(
                                  AnalyticsScreen.addReminder,
                                  'date_field',
                                );
                                showSelectDateSheet(controller);
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 12.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.whiteColor,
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
                                        borderRadius: BorderRadius.circular(
                                          8.r,
                                        ),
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
                                          title:
                                              controller.formattedSelectedDate,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          textColor: AppColors.blackColor,
                                        ),
                                      ),
                                    ),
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
                            SizedBox(height: 16.h),
                            Obx(
                              () => _FieldLabel(
                                ReminderL10n.yearLabel(
                                  controller.selectedOccasion.value,
                                ),
                              ),
                            ),
                            SizedBox(height: 8.h),
                            GestureDetector(
                              onTap: () {
                                LogEventManager.logClick(
                                  AnalyticsScreen.addReminder,
                                  'year_field',
                                );
                                showSelectYearSheet(controller);
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 13.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.whiteColor,
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                                child: Row(
                                  children: [
                                    Obx(
                                      () => CommonText.text(
                                        title:
                                            '${controller.selectedYear.value}',
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.blackColor,
                                      ),
                                    ),
                                    SizedBox(width: 10.w),
                                    Expanded(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Obx(
                                          () => Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 10.w,
                                              vertical: 4.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryPink
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(9999.r),
                                            ),
                                            child: CommonText.text(
                                              title: ReminderL10n.yearBadge(
                                                controller
                                                    .selectedOccasion
                                                    .value,
                                                controller.turningAge,
                                              ),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              textColor: AppColors.primaryPink,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    CommonText.text(
                                      title: AppStrings.editYear,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      textColor: AppColors.blackColor
                                          .withValues(alpha: 0.65),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: 16.h),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CommonText.text(
                                        title: AppStrings.repeatAnnually,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.blackColor,
                                      ),
                                      SizedBox(height: 2.h),
                                      Obx(
                                        () => CommonText.text(
                                          title: controller.repeatAnnually.value
                                              ? AppStrings.repeatAnnuallyOn(
                                                  controller
                                                      .formattedSelectedDate,
                                                )
                                              : AppStrings.repeatAnnuallyOff(
                                                  controller
                                                      .formattedSelectedDate,
                                                ),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w400,
                                          textColor: AppColors.blackColor
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Obx(
                                  () => CommonSwitch(
                                    value: controller.repeatAnnually.value,
                                    onChanged: (v) {
                                      LogEventManager.logClick(
                                        AnalyticsScreen.addReminder,
                                        'repeat_switch',
                                        {'value': v},
                                      );
                                      controller.setRepeatAnnually(v);
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),

                      // ── Card 3: Notification Timing & Reminder Time ───
                      _SectionCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: CommonText.text(
                                    title: AppStrings.notificationTiming,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    textColor: AppColors.blackColor,
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                CommonText.text(
                                  title: AppStrings.multiSelect,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  textColor: AppColors.primaryPink,
                                ),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            Row(
                              children: [
                                Expanded(
                                  child: Obx(
                                    () => _TimingTile(
                                      timingKey: 'on_day',
                                      title: AppStrings.onTheDay,
                                      subtitle: AppStrings.timePrompt(
                                        controller.formattedReminderTime,
                                      ),
                                      controller: controller,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _TimingTile(
                                    timingKey: '1_day',
                                    title: AppStrings.oneDayBefore,
                                    subtitle: AppStrings.oneDayBeforeSub,
                                    controller: controller,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                            Row(
                              children: [
                                Expanded(
                                  child: _TimingTile(
                                    timingKey: '3_days',
                                    title: AppStrings.threeDaysBefore,
                                    subtitle: AppStrings.threeDaysBeforeSub,
                                    controller: controller,
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _TimingTile(
                                    timingKey: '1_week',
                                    title: AppStrings.oneWeekBefore,
                                    subtitle: AppStrings.oneWeekBeforeSub,
                                    controller: controller,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 16.h),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: CommonText.text(
                                    title: AppStrings.reminderTime,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    textColor: AppColors.blackColor.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                GestureDetector(
                                  onTap: () {
                                    LogEventManager.logClick(
                                      AnalyticsScreen.addReminder,
                                      'time_field',
                                    );
                                    showReminderTimeSheet(controller);
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: 8.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryPink.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        9999.r,
                                      ),
                                    ),
                                    child: Obx(
                                      () => CommonText.text(
                                        title:
                                            '${controller.formattedReminderTime}  ›',
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.blackColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16.h),
                    ],
                  ),
                ),
              ),

              // ── Fixed Bottom Save Reminder CTA ────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 12.h),
                child: CommonButton.primary(
                  onTap: controller.saveReminder,
                  title: AppStrings.saveReminder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;

  const _SectionCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColors.captionCardBg,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: child,
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return CommonText.text(
      title: text,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      textColor: AppColors.blackColor.withValues(alpha: 0.75),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChoiceChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          gradient: isSelected ? AppColors.primaryGradient : null,
          color: isSelected ? null : AppColors.whiteColor,
          borderRadius: BorderRadius.circular(9999.r),
        ),
        alignment: Alignment.center,
        child: CommonText.text(
          title: label,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          textColor: isSelected ? AppColors.whiteColor : AppColors.blackColor,
          maxLines: 1,
        ),
      ),
    );
  }
}

class _TimingTile extends StatelessWidget {
  final String timingKey;
  final String title;
  final String subtitle;
  final RemindersController controller;

  const _TimingTile({
    required this.timingKey,
    required this.title,
    required this.subtitle,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isAvailable = controller.isTimingAvailable(timingKey);
      final isSelected =
          isAvailable && controller.selectedTimings.contains(timingKey);
      return Opacity(
        opacity: isAvailable ? 1.0 : 0.42,
        child: GestureDetector(
          onTap: () {
            LogEventManager.logClick(AnalyticsScreen.addReminder, 'timing', {
              'timing': timingKey,
            });
            controller.toggleTiming(timingKey);
          },
          child: Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: CommonText.text(
                        title: title,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        textColor: AppColors.blackColor,
                      ),
                    ),
                    Container(
                      width: 18.r,
                      height: 18.r,
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppColors.primaryGradient : null,
                        color: isSelected
                            ? null
                            : AppColors.primaryPink.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check,
                              size: 12.r,
                              color: AppColors.whiteColor,
                            )
                          : null,
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                CommonText.text(
                  title: subtitle,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.55),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Slides the tapped chip to the middle of its horizontal row so a chip
/// that was cut off at the edge (e.g. "Graduation") comes fully into view.
/// Only the chip row scrolls, not the page.
void _scrollChipIntoView(BuildContext chipContext) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!chipContext.mounted) return;
    final scrollable = Scrollable.maybeOf(chipContext);
    final renderObject = chipContext.findRenderObject();
    if (scrollable == null || renderObject == null) return;
    scrollable.position.ensureVisible(
      renderObject,
      alignment: 0.5,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  });
}
