import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
import '../../utils/app_toast.dart';
import '../../utils/common_text.dart';
import '../../utils/share_helper.dart';
import '../../utils/share_texts.dart';

class AgeResultScreen extends StatefulWidget {
  const AgeResultScreen({super.key});

  @override
  State<AgeResultScreen> createState() => _AgeResultScreenState();
}

class _AgeResultScreenState extends State<AgeResultScreen>
    with ScreenAnalyticsMixin<AgeResultScreen> {
  late final controller = Get.find<AgeCalculatorController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.ageResult;

  final GlobalKey _shareKey = GlobalKey();
  bool _isPreparingShare = false;

  /// Captures the result card as a PNG and shares it with a short message
  /// (years / months / days) + the app link.
  Future<void> _shareResult() async {
    if (_isPreparingShare || ShareHelper.isSharing) return;
    LogEventManager.logClick(AnalyticsScreen.ageResult, 'share', {
      'years': controller.years.value,
    });
    final pixelRatio = MediaQuery.devicePixelRatioOf(context).clamp(2.0, 3.0);
    setState(() => _isPreparingShare = true);
    try {
      // Let the current frame finish so the capture is fully painted.
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _shareKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('no boundary');
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) throw StateError('no bytes');

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/age_result_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);

      final text = ShareTexts.ageResult(
        years: controller.years.value,
        months: controller.months.value,
        days: controller.days.value,
      );
      if (mounted) setState(() => _isPreparingShare = false);
      // shareFiles adds the app link to the text.
      await ShareHelper.shareFiles(
        files: [
          XFile(file.path, mimeType: 'image/png', name: 'age_result.png'),
        ],
        text: text,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Age result share error: $e');
      AppToast.showInfo(AppStrings.failedToShare);
    } finally {
      if (mounted && _isPreparingShare) {
        setState(() => _isPreparingShare = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnAgeResultBack,
      onPopped: controller.stopLiveTicker,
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
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.btnAgeResultBack,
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
                        title: AppStrings.result,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.blackColor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Share: result as an image + text + app link.
                    GestureDetector(
                      onTap: _shareResult,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: EdgeInsets.all(6.r),
                        child: _isPreparingShare
                            ? SizedBox(
                                width: 20.r,
                                height: 20.r,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primaryPink,
                                ),
                              )
                            : Icon(
                                Icons.share_rounded,
                                size: 22.r,
                                color: AppColors.blackColor,
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Content ───────────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  // Captured (whole, even the scrolled-off part) for share.
                  // The padding is inside the capture, so the shared image
                  // has the same white margins as the screen.
                  child: RepaintBoundary(
                    key: _shareKey,
                    child: Container(
                      color: AppColors.whiteColor,
                      padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 24.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dates Card
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.reminderCardBg,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Column(
                              children: [
                                _InfoRow(
                                  label: AppStrings.currentDate,
                                  value: controller.formatDate(
                                    controller.currentDate,
                                  ),
                                ),
                                Divider(
                                  height: 1,
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.06,
                                  ),
                                ),
                                Obx(
                                  () => _InfoRow(
                                    label: AppStrings.dateOfBirthTitleCase,
                                    value: controller.formatDate(
                                      controller.dob.value,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 18.h),

                          // YOUR AGE IS
                          CommonText.text(
                            title: AppStrings.yourAgeIs,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            textColor: AppColors.blackColor.withValues(
                              alpha: 0.75,
                            ),
                          ),
                          SizedBox(height: 10.h),
                          Obx(
                            () => Row(
                              children: [
                                Expanded(
                                  child: _AgeStatBox(
                                    value: '${controller.years.value}',
                                    label: AppStrings.years,
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _AgeStatBox(
                                    value: '${controller.months.value}',
                                    label: AppStrings.months,
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _AgeStatBox(
                                    value: '${controller.days.value}',
                                    label: AppStrings.days,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 18.h),

                          // NEXT BIRTHDAY
                          CommonText.text(
                            title: AppStrings.nextBirthday,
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
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.reminderCardBg,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Obx(
                              () => Column(
                                children: [
                                  _InfoRow(
                                    label: AppStrings.birthdayLabel,
                                    value:
                                        controller.nextBirthdayFormatted.value,
                                  ),
                                  Divider(
                                    height: 1,
                                    color: AppColors.blackColor.withValues(
                                      alpha: 0.06,
                                    ),
                                  ),
                                  _InfoRow(
                                    label: AppStrings.dayOfTheWeek,
                                    value: controller.nextBirthdayWeekday.value,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 18.h),

                          // YOU ALREADY LIVED
                          CommonText.text(
                            title: AppStrings.youAlreadyLived,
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
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.reminderCardBg,
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                            child: Obx(
                              () => Column(
                                children: [
                                  _InfoRow(
                                    label: AppStrings.inYears,
                                    value: controller.totalText(
                                      controller.totalYears.value,
                                    ),
                                  ),
                                  _divider(),
                                  _InfoRow(
                                    label: AppStrings.inMonths,
                                    value: controller.totalText(
                                      controller.totalMonths.value,
                                    ),
                                  ),
                                  _divider(),
                                  _InfoRow(
                                    label: AppStrings.inWeeks,
                                    value: controller.totalText(
                                      controller.totalWeeks.value,
                                    ),
                                  ),
                                  _divider(),
                                  _InfoRow(
                                    label: AppStrings.inDays,
                                    value: controller.totalText(
                                      controller.totalDays.value,
                                    ),
                                  ),
                                  _divider(),
                                  _InfoRow(
                                    label: AppStrings.inHours,
                                    value: controller.totalText(
                                      controller.totalHours.value,
                                    ),
                                  ),
                                  _divider(),
                                  _InfoRow(
                                    label: AppStrings.inMinutes,
                                    value: controller.totalText(
                                      controller.totalMinutes.value,
                                    ),
                                  ),
                                  _divider(),
                                  _InfoRow(
                                    label: AppStrings.inSeconds,
                                    value: controller.totalText(
                                      controller.totalSeconds.value,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 0.h),
                child: const DynamicAdWidget(
                  adLabel: ADLabelKey.ageResultBottomAd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 1, color: AppColors.blackColor.withValues(alpha: 0.06));
}

class _AgeStatBox extends StatelessWidget {
  final String value;
  final String label;

  const _AgeStatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColors.reminderCardBg,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: [
          CommonText.text(
            title: value,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            textColor: AppColors.primaryPink,
          ),
          SizedBox(height: 4.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: CommonText.text(
              title: label,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              textColor: AppColors.blackColor.withValues(alpha: 0.7),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 13.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: CommonText.text(
              title: label,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              textColor: AppColors.blackColor,
            ),
          ),
          SizedBox(width: 12.w),
          Flexible(
            child: CommonText.text(
              title: value,
              fontSize: 13,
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
