import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/reminders/reminders_controller.dart';
import '../../data/models/reminder_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_switch.dart';
import '../../utils/common_text.dart';
import '../../utils/reminder_l10n.dart';
import 'reminder_pickers.dart';

class ReminderDetailScreen extends StatefulWidget {
  const ReminderDetailScreen({super.key});

  @override
  State<ReminderDetailScreen> createState() => _ReminderDetailScreenState();
}

class _ReminderDetailScreenState extends State<ReminderDetailScreen>
    with ScreenAnalyticsMixin<ReminderDetailScreen> {
  late final controller = Get.find<RemindersController>();

  // Read once: Get.arguments follows the top route, so while the delete
  // sheet is open it is null and the screen behind went blank.
  late final String reminderId = Get.arguments as String? ?? '';

  @override
  String get analyticsScreenName => AnalyticsScreen.reminderDetail;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnReminderDetailBack,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        // No text fields here; avoids an overflow flash when returning from
        // Edit Reminder while the keyboard is still closing.
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          bottom: false,
          child: Obx(() {
            final item = controller.reminders.firstWhereOrNull(
              (r) => r.id == reminderId,
            );
            if (item == null) {
              return const SizedBox.shrink();
            }

            final firstName = item.fullName.trim().split(RegExp(r'\s+')).first;

            return Column(
              children: [
                // ── AppBar ──────────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          logBackClick();
                          ADService.showBackHomeButtonAd(
                            buttonKey: ADLabelKey.btnReminderDetailBack,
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
                      Expanded(
                        child: CommonText.text(
                          title: AppStrings.detailsTitle(firstName),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(
                            AnalyticsScreen.reminderDetail,
                            'delete_icon',
                          );
                          showDeleteReminderSheet(
                            controller,
                            item,
                            _formatFullDate(item),
                          );
                        },
                        child: Padding(
                          padding: EdgeInsets.all(6.r),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 22.r,
                            color: AppColors.blackColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Content ─────────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 24.h),
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Summary Card
                        Container(
                          padding: EdgeInsets.all(14.r),
                          decoration: BoxDecoration(
                            color: AppColors.captionCardBg,
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Row(
                            children: [
                              _buildAvatar(item),
                              SizedBox(width: 14.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CommonText.text(
                                      title: item.fullName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      textColor: AppColors.blackColor,
                                    ),
                                    SizedBox(height: 3.h),
                                    CommonText.text(
                                      title:
                                          '${ReminderL10n.occasion(item.occasion)} • ${_formatFullDate(item)}',
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      textColor: AppColors.blackColor
                                          .withValues(alpha: 0.6),
                                    ),
                                    SizedBox(height: 3.h),
                                    CommonText.text(
                                      title: item.daysUntil == 0
                                          ? AppStrings.todayExclaim
                                          : item.daysUntil == 1
                                          ? 'tomorrow'.tr
                                          : AppStrings.daysToGo(item.daysUntil),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      textColor: AppColors.blackColor
                                          .withValues(alpha: 0.65),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 20.h),

                        // DETAILS Section
                        CommonText.text(
                          title: AppStrings.detailsSection,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor.withValues(
                            alpha: 0.75,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.captionCardBg,
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Column(
                            children: [
                              _DetailRow(
                                label: AppStrings.occasion,
                                value: ReminderL10n.occasion(item.occasion),
                              ),
                              Divider(
                                height: 1,
                                color: AppColors.blackColor.withValues(
                                  alpha: 0.06,
                                ),
                              ),
                              _DetailRow(
                                label: AppStrings.relationship,
                                value: ReminderL10n.relationship(
                                  item.relationship,
                                ),
                              ),
                              Divider(
                                height: 1,
                                color: AppColors.blackColor.withValues(
                                  alpha: 0.06,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.symmetric(vertical: 10.h),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: CommonText.text(
                                        title: AppStrings.repeatAnnually,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.blackColor,
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    CommonSwitch(
                                      value: item.repeatAnnually,
                                      onChanged: (v) {
                                        LogEventManager.logClick(
                                          AnalyticsScreen.reminderDetail,
                                          'repeat_switch',
                                          {'value': v},
                                        );
                                        controller.toggleRepeatAnnually(
                                          item.id,
                                          v,
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 20.h),

                        // NOTIFICATION TIMING Section
                        CommonText.text(
                          title: AppStrings.notificationTimingSection,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor.withValues(
                            alpha: 0.75,
                          ),
                        ),
                        SizedBox(height: 10.h),
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(14.r),
                          decoration: BoxDecoration(
                            color: AppColors.captionCardBg,
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Column(
                            children: [
                              if (item.notificationTimings.isNotEmpty) ...[
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: item.notificationTimings.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 10.w,
                                        mainAxisSpacing: 10.h,
                                        childAspectRatio: 2.4,
                                      ),
                                  itemBuilder: (_, i) {
                                    final key = item.notificationTimings[i];
                                    return Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 12.w,
                                        vertical: 10.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.whiteColor,
                                        borderRadius: BorderRadius.circular(
                                          14.r,
                                        ),
                                      ),
                                      // Fixed-height grid cell: long
                                      // translations (ru/de/fil subtitles)
                                      // wrap, and if the text gets taller
                                      // than the cell it scales down
                                      // instead of overflowing.
                                      child: LayoutBuilder(
                                        builder: (context, constraints) => FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: SizedBox(
                                            width: constraints.maxWidth,
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                CommonText.text(
                                                  title:
                                                      ReminderL10n.timingTitle(
                                                        key,
                                                      ),
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  textColor:
                                                      AppColors.blackColor,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                SizedBox(height: 2.h),
                                                CommonText.text(
                                                  title: ReminderL10n.timingSubtitle(
                                                    key,
                                                    onDayTime:
                                                        ReminderL10n.formatTime(
                                                          item.reminderHour,
                                                          item.reminderMinute,
                                                          item.isAm,
                                                        ),
                                                  ),
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w400,
                                                  textColor: AppColors
                                                      .blackColor
                                                      .withValues(alpha: 0.55),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                SizedBox(height: 12.h),
                                Divider(
                                  height: 1,
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.06,
                                  ),
                                ),
                                SizedBox(height: 12.h),
                              ],
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: CommonText.text(
                                      title: AppStrings.reminderTime,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      textColor: AppColors.blackColor,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  CommonText.text(
                                    title: ReminderL10n.formatTime(
                                      item.reminderHour,
                                      item.reminderMinute,
                                      item.isAm,
                                    ),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    textColor: AppColors.blackColor.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Bottom Edit Reminder CTA ────────────────────────────
                Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 12.h),
                  child: CommonButton.primary(
                    onTap: () => controller.openEditReminder(item),
                    title: AppStrings.editReminder,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 0.h),
                  child: const DynamicAdWidget(
                    adLabel: ADLabelKey.reminderDetailBottomAd,
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildAvatar(ReminderModel item) {
    if (item.photoPath != null && item.photoPath!.isNotEmpty) {
      return ClipOval(
        child: Image.file(
          File(item.photoPath!),
          width: 58.r,
          height: 58.r,
          fit: BoxFit.cover,
          // Photo deleted from the phone: show the initials instead.
          errorBuilder: (_, _, _) => _initialsAvatar(item),
        ),
      );
    }
    return _initialsAvatar(item);
  }

  /// The upcoming date, e.g. "Mon, Jan 4, 2027". The weekday and year are
  /// both from the next occurrence (the birth year here gave a weekday that
  /// didn't match the year shown).
  String _formatFullDate(ReminderModel item) {
    final date = item.nextOccurrence;
    final wd = ReminderL10n.weekday(date.weekday);
    final mon = ReminderL10n.shortMonthName(date.month);
    return '$wd, $mon ${date.day}, ${date.year}';
  }

  Widget _initialsAvatar(ReminderModel item) => Container(
    width: 58.r,
    height: 58.r,
    decoration: BoxDecoration(color: item.avatarColor, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: CommonText.text(
      title: item.initials,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      textColor: AppColors.whiteColor,
    ),
  );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: CommonText.text(
              title: label,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              textColor: AppColors.blackColor,
            ),
          ),
          SizedBox(width: 12.w),
          Flexible(
            child: CommonText.text(
              title: value,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              textColor: AppColors.blackColor.withValues(alpha: 0.75),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
