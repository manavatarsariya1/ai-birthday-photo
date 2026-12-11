import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../controllers/settings/settings_controller.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen>
    with ScreenAnalyticsMixin<FeedbackScreen> {
  late final controller = Get.find<SettingsController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.feedback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      body: SafeArea(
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
                      Get.back();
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
                  CommonText.text(
                    title: 'feedback'.tr,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    textColor: AppColors.blackColor,
                  ),
                ],
              ),
            ),

            // ── Form ──────────────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 24.h),
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CommonText.text(
                      title: 'howIsYourJourney'.tr,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor.withValues(alpha: 0.75),
                    ),
                    SizedBox(height: 10.h),

                    // Mood Selector Card
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 12.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.reminderCardBg,
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                          SettingsController.moods.length,
                          (i) {
                            final mood = SettingsController.moods[i];
                            return Expanded(
                              child: Obx(() {
                                final isSelected =
                                    controller.selectedMoodIndex.value == i;
                                return GestureDetector(
                                  onTap: () {
                                    LogEventManager.logClick(
                                      AnalyticsScreen.feedback,
                                      'mood',
                                      {'rating': i + 1},
                                    );
                                    controller.selectedMoodIndex.value = i;
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 8.h,
                                      horizontal: 4.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? AppColors.primaryPink.withValues(
                                              alpha: 0.14,
                                            )
                                          : AppColors.transparentColor,
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          mood['emoji'] ?? '',
                                          style: TextStyle(fontSize: 22.sp),
                                        ),
                                        SizedBox(height: 6.h),
                                        // Long labels (e.g. Bengali) shrink to
                                        // one line instead of wrapping.
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: CommonText.text(
                                            title: (mood['key'] ?? '').tr,
                                            fontSize: 10.5,
                                            maxLines: 1,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            textColor: isSelected
                                                ? AppColors.blackColor
                                                : AppColors.blackColor
                                                      .withValues(alpha: 0.55),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            );
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: 20.h),

                    // Topics
                    CommonText.text(
                      title: 'whatIsThisAbout'.tr,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor.withValues(alpha: 0.75),
                    ),
                    SizedBox(height: 10.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: SettingsController.topics.map((topic) {
                        return Obx(() {
                          final isSelected =
                              controller.selectedTopic.value == topic;
                          return GestureDetector(
                            onTap: () {
                              LogEventManager.logClick(
                                AnalyticsScreen.feedback,
                                'topic_chip',
                                {'topic': topic},
                              );
                              controller.selectedTopic.value = topic;
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 14.w,
                                vertical: 9.h,
                              ),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? AppColors.primaryGradient
                                    : null,
                                color: isSelected
                                    ? null
                                    : AppColors.reminderCardBg,
                                borderRadius: BorderRadius.circular(9999.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _topicIcon(topic),
                                    size: 15.r,
                                    color: isSelected
                                        ? AppColors.whiteColor
                                        : AppColors.primaryPink,
                                  ),
                                  SizedBox(width: 6.w),
                                  CommonText.text(
                                    title:
                                        (SettingsController.topicKeys[topic] ??
                                                topic)
                                            .tr,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    textColor: isSelected
                                        ? AppColors.whiteColor
                                        : AppColors.blackColor,
                                  ),
                                ],
                              ),
                            ),
                          );
                        });
                      }).toList(),
                    ),
                    SizedBox(height: 20.h),

                    // Detailed Feedback Card
                    Container(
                      padding: EdgeInsets.all(14.r),
                      decoration: BoxDecoration(
                        color: AppColors.reminderCardBg,
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.edit_note_rounded,
                                      size: 18.r,
                                      color: AppColors.primaryPink,
                                    ),
                                    SizedBox(width: 6.w),
                                    Flexible(
                                      child: CommonText.text(
                                        title: 'detailedFeedback'.tr,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.blackColor,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    SizedBox(width: 6.w),
                                    // Not required — can be sent empty.
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 7.w,
                                        vertical: 2.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryPink.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          9999.r,
                                        ),
                                      ),
                                      child: CommonText.text(
                                        title: AppStrings.optional,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.primaryPink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Obx(
                                () => CommonText.text(
                                  title:
                                      '${controller.feedbackLength.value} / 500',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w400,
                                  textColor: AppColors.blackColor.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 10.h),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: TextField(
                              controller: controller.feedbackController,
                              maxLines: 6,
                              maxLength: 500,
                              // Leading spaces are blocked; trying to type
                              // them shows the warning below.
                              inputFormatters: [
                                _NoLeadingSpaceFormatter(
                                  onBlocked: () =>
                                      controller.feedbackSpaceWarning.value =
                                          true,
                                ),
                              ],
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                color: AppColors.blackColor,
                              ),
                              decoration: InputDecoration(
                                hintText: 'feedbackDetailsHint'.tr,
                                hintStyle: TextStyle(
                                  fontSize: 12.5.sp,
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                                counterText: '',
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.all(12.r),
                              ),
                            ),
                          ),
                          // Spaces-only warning.
                          Obx(
                            () => AnimatedSize(
                              duration: const Duration(milliseconds: 180),
                              child: controller.feedbackSpaceWarning.value
                                  ? Padding(
                                      padding: EdgeInsets.only(top: 8.h),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.error_outline,
                                            size: 14.r,
                                            color: AppColors.errorColor,
                                          ),
                                          SizedBox(width: 5.w),
                                          Expanded(
                                            child: CommonText.text(
                                              title: AppStrings
                                                  .feedbackSpacesWarning,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              textColor: AppColors.errorColor,
                                              maxLines: 2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                  : const SizedBox(width: double.infinity),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Bottom Send Feedback CTA ──────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 20.h),
              child: CommonButton.primary(
                onTap: controller.submitFeedback,
                title: 'sendFeedback'.tr,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _topicIcon(String topic) {
    switch (topic) {
      case 'New Style / Template':
        return Icons.auto_awesome_outlined;
      case 'AI Photo Quality':
        return Icons.camera_outlined;
      case 'Video Generation':
        return Icons.movie_creation_outlined;
      case 'Birthday Reminders':
        return Icons.notifications_active_outlined;
      case 'Bug or Glitch':
        return Icons.bug_report_outlined;
      case 'Other Ideas':
        return Icons.lightbulb_outline_rounded;
      default:
        return Icons.auto_awesome_outlined;
    }
  }
}

/// Blocks text that starts with whitespace (so the field can't hold only
/// spaces) and tells the screen, which then shows a warning.
class _NoLeadingSpaceFormatter extends TextInputFormatter {
  final VoidCallback onBlocked;

  _NoLeadingSpaceFormatter({required this.onBlocked});

  static final RegExp _leading = RegExp(r'^\s+');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!_leading.hasMatch(newValue.text)) return newValue;
    onBlocked();
    final cleaned = newValue.text.replaceFirst(_leading, '');
    final removed = newValue.text.length - cleaned.length;
    final offset = (newValue.selection.baseOffset - removed).clamp(
      0,
      cleaned.length,
    );
    return TextEditingValue(
      text: cleaned,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
