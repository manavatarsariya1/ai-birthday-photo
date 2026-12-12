import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/card/card_creation_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';

class AddCardDetailsScreen extends StatefulWidget {
  const AddCardDetailsScreen({super.key});

  @override
  State<AddCardDetailsScreen> createState() => _AddCardDetailsScreenState();
}

class _AddCardDetailsScreenState extends State<AddCardDetailsScreen>
    with ScreenAnalyticsMixin<AddCardDetailsScreen> {
  late final controller = Get.put(CardCreationController());

  @override
  String get analyticsScreenName => AnalyticsScreen.addCardDetails;

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    final argUrl = args is Map ? args['imageUrl']?.toString() : args as String?;
    if (argUrl != null && argUrl.isNotEmpty) {
      controller.templateImageUrl.value = argUrl;
    }

    return Obx(
      () => PopScope(
        // Back is blocked while generating; otherwise the card_form_back ad,
        // then back.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || controller.isGenerating.value) return;
          ADService.showBackHomeButtonAd(
            buttonKey: ADLabelKey.btnCardFormBack,
            onProceed: () => Get.back(),
          );
        },
        child: Scaffold(
          backgroundColor: AppColors.whiteColor,
          body: SafeArea(
            child: Column(
              children: [
                // ── AppBar ────────────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: controller.isGenerating.value
                            ? null
                            : () {
                                logBackClick();
                                ADService.showBackHomeButtonAd(
                                  buttonKey: ADLabelKey.btnCardFormBack,
                                  onProceed: () => Get.back(),
                                );
                              },
                        child: Padding(
                          padding: EdgeInsets.all(6.r),
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20.r,
                            color: AppColors.blackColor.withValues(
                              alpha: controller.isGenerating.value ? 0.35 : 1,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      CommonText.text(
                        title: 'addDetails'.tr,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.blackColor,
                      ),
                    ],
                  ),
                ),

                // ── Form ──────────────────────────────────────────────────
                Expanded(
                  child: AbsorbPointer(
                    absorbing: controller.isGenerating.value,
                    child: Opacity(
                      opacity: controller.isGenerating.value ? 0.55 : 1,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 24.h),
                        physics: const ClampingScrollPhysics(),
                        child: Column(
                          children: [
                            // One photo slot per image the template needs
                            // (2 → e.g. "Add Male" + "Add Female").
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (
                                  var i = 0;
                                  i < controller.imageCount;
                                  i++
                                ) ...[
                                  if (i > 0) SizedBox(width: 28.w),
                                  _PhotoSlot(controller: controller, slot: i),
                                ],
                              ],
                            ),
                            SizedBox(height: 4.h),
                            CommonText.text(
                              title: 'usedForCelebrationCards'.tr,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              textColor: AppColors.blackColor.withValues(
                                alpha: 0.45,
                              ),
                            ),
                            Obx(() {
                              if (controller.photoErrorText.value.isEmpty) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: EdgeInsets.only(top: 6.h),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.error_outline,
                                      size: 14.r,
                                      color: AppColors.errorColor,
                                    ),
                                    SizedBox(width: 4.w),
                                    Flexible(
                                      child: CommonText.text(
                                        title: controller.photoErrorText.value,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w500,
                                        textColor: AppColors.errorColor,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            SizedBox(height: 18.h),

                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(14.r),
                              decoration: BoxDecoration(
                                color: AppColors.reminderCardBg,
                                borderRadius: BorderRadius.circular(18.r),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text.rich(
                                    TextSpan(
                                      text: 'fullName'.tr,
                                      children: [
                                        TextSpan(
                                          text: 'optionalSuffix'.tr,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w400,
                                            color: AppColors.blackColor
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                      ],
                                    ),
                                    style: TextStyle(
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.blackColor.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                  SizedBox(height: 8.h),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.whiteColor,
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                    child: TextField(
                                      controller: controller.nameController,
                                      focusNode: controller.nameFocusNode,
                                      readOnly: controller.isGenerating.value,
                                      inputFormatters: [
                                        // No leading space, no new line,
                                        // and never two spaces in a row.
                                        FilteringTextInputFormatter.deny(
                                          RegExp(r'^\s+'),
                                        ),
                                        FilteringTextInputFormatter.deny(
                                          RegExp(r'[\n\r\t]'),
                                        ),
                                        FilteringTextInputFormatter.deny(
                                          RegExp(r'(?<= ) '),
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
                                        hintText: 'nameHintSophia'.tr,
                                        hintStyle: TextStyle(
                                          fontSize: 14.sp,
                                          color: AppColors.blackColor
                                              .withValues(alpha: 0.35),
                                        ),
                                        prefixIcon: Icon(
                                          Icons.person_outline_rounded,
                                          size: 20.r,
                                          color: AppColors.blackColor
                                              .withValues(alpha: 0.55),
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
                                    if (controller
                                        .nameErrorText
                                        .value
                                        .isEmpty) {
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
                                              title: controller
                                                  .nameErrorText
                                                  .value,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                              textColor: AppColors.errorColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 20.h),
                  child: CommonButton.primary(
                    onTap: () {
                      if (!controller.validateCardInputs()) return;
                      ADService.showActionAd(
                        adLabel: ADLabelKey.cardGenerateButton,
                        onProceed: controller.generateCard,
                      );
                    },
                    title: 'generateCard'.tr,
                    isLoading: controller.isGenerating.value,
                    loadingText: 'generating'.tr,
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

/// One tappable photo circle with its label ("Add Photo" / "Add Male" /
/// "Add Female"). Red border when it is still empty after Generate.
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({required this.controller, required this.slot});

  final CardCreationController controller;
  final int slot;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        LogEventManager.logClick(AnalyticsScreen.addCardDetails, 'add_photo', {
          'slot': slot + 1,
        });
        controller.pickPhoto(slot: slot);
      },
      child: SizedBox(
        width: 110.w,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Obx(() {
                  final path = controller.photoPaths[slot];
                  final hasError = controller.photoSlotErrors[slot];
                  return Container(
                    width: 84.r,
                    height: 84.r,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPink.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: hasError
                          ? Border.all(color: AppColors.errorColor, width: 1.5)
                          : null,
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
                      Icons.edit_outlined,
                      size: 15.r,
                      color: AppColors.whiteColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: CommonText.text(
                title: controller.slotLabel(slot),
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                maxLines: 1,
                textColor: AppColors.blackColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
