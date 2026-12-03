import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../controllers/creation/creation_controller.dart';
import '../../data/models/creation_model.dart';
import '../../routes/app_routes.dart';
import '../../services/paywall_flow_service.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_birthday_dialog.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/common_unlock_dialog.dart';
import '../../utils/share_helper.dart';

class CreationPreviewScreen extends StatefulWidget {
  const CreationPreviewScreen({super.key});

  @override
  State<CreationPreviewScreen> createState() => _CreationPreviewScreenState();
}

class _CreationPreviewScreenState extends State<CreationPreviewScreen> {
  bool _showWatermark = true;

  @override
  Widget build(BuildContext context) {
    final item = Get.arguments as CreationItemModel?;
    final controller = Get.isRegistered<CreationController>()
        ? Get.find<CreationController>()
        : Get.put(CreationController());
    LogEventManager.logEvent('creation_preview_view');

    return Scaffold(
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
                    onTap: () => Get.back(),
                    child: Padding(
                      padding: EdgeInsets.all(6.r),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.r,
                        color: AppColors.blackColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => Get.offAllNamed(AppRoutes.home),
                    child: Padding(
                      padding: EdgeInsets.all(6.r),
                      child: Icon(
                        Icons.home_outlined,
                        size: 22.r,
                        color: AppColors.blackColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  GestureDetector(
                    onTap: () {
                      if (item == null) return;
                      CommonBirthdayDialog.show(
                        type: BirthdayDialogType.delete,
                        title: 'Delete Creation?',
                        message:
                            'Are you sure you want to permanently delete this creation? This action cannot be undone.',
                        confirmText: 'Yes, Delete',
                        cancelText: 'Cancel',
                        onConfirm: () {
                          controller.deleteSingle(item.id);
                          Get.back();
                          AppToast.showSuccess('Deleted successfully');
                        },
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

            // ── Full Preview Card ─────────────────────────────────────
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 18.h),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20.r),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item != null && item.type == 'video')
                        (item.path.startsWith('http')
                            ? Image.network(item.path, fit: BoxFit.cover)
                            : File(item.path).existsSync()
                                ? Image.file(
                                    File(item.path),
                                    fit: BoxFit.cover,
                                  )
                                : Container(color: AppColors.reminderCardBg))
                      else if (item != null && item.path.startsWith('http'))
                        InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox.expand(
                            child: Image.network(
                              item.path,
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                            ),
                          ),
                        )
                      else if (item != null && File(item.path).existsSync())
                        InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox.expand(
                            child: Image.file(
                              File(item.path),
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                            ),
                          ),
                        )
                      else
                        Container(color: AppColors.reminderCardBg),

                      if (_showWatermark)
                        Positioned(
                          right: 6.w,
                          bottom: 6.h,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              CommonUnlockDialog.show(
                                title: 'Remove Watermark',
                                subtitle:
                                    'Watch an ad to remove the watermark, or Go premium for watermark free downloads',
                                buttonTitle: 'Remove Watermark (Ad)',
                                onPrimaryTap: () {
                                  setState(() => _showWatermark = false);
                                },
                                onUpgradeTap: () =>
                                    PaywallFlowService.openInApp(),
                              );
                            },
                            child: Padding(
                              padding: EdgeInsets.only(
                                top: 8.r,
                                right: 8.r,
                                left: 4.w,
                                bottom: 4.h,
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 5.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.blackColor
                                          .withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: CommonText.text(
                                      title: AppStrings.appName,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      textColor: AppColors.whiteColor,
                                    ),
                                  ),
                                  Positioned(
                                    top: -6.r,
                                    right: -6.r,
                                    child: Container(
                                      width: 18.r,
                                      height: 18.r,
                                      decoration: const BoxDecoration(
                                        color: AppColors.whiteColor,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.close,
                                        size: 12.r,
                                        color: AppColors.blackColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // ── Share Button ──────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 12.h),
              child: CommonButton.primary(
                onTap: () {
                  if (item != null &&
                      item.path.isNotEmpty &&
                      File(item.path).existsSync()) {
                    controller.shareCreation(item);
                  } else {
                    ShareHelper.shareText(appShareMessage);
                  }
                },
                title: 'Share',
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 0.h),
              child: const DynamicAdWidget(
                adLabel: ADLabelKey.creationDetailBottomAd,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
