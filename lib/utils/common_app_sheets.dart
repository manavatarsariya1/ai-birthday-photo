import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../constant/app_assets.dart';
import '../constant/app_strings.dart';
import '../routes/app_routes.dart';
import '../services/log_event_manager.dart';
import '../services/paywall_flow_service.dart';
import '../theme/app_colors.dart';
import 'common_button.dart';
import 'common_text.dart';

class CommonAppSheets {
  CommonAppSheets._();

  // Analytics sheet keys (match the existing `{key}_view` events).
  static const String _insufficientCreditsSheet = 'insufficient_credits_sheet';
  static const String _photoAccessSheet = 'photo_access_sheet';
  static const String _notificationSheet = 'notification_sheet';
  static const String _exactAlarmSheet = 'exact_alarm_sheet';

  static Future<void> showInsufficientCredits() {
    LogEventManager.logEvent('insufficient_credits_sheet_view');
    return _showIllustrationSheet(
      sheetKey: _insufficientCreditsSheet,
      title: AppStrings.insufficientCredits,
      subtitle: AppStrings.insufficientCreditsSubtitle,
      imagePath: AppAssets.imgInsufficientCoins,
      primaryTitle: AppStrings.getMoreCredits,
      secondaryTitle: AppStrings.cancel,
      onPrimaryTap: () {
        LogEventManager.logClick(_insufficientCreditsSheet, 'buy');
        Get.back();
        PaywallFlowService.openForCoins(entry: 'insufficient_coins');
      },
    );
  }

  static Future<void> showPhotoAccess({VoidCallback? onAllow}) {
    LogEventManager.logEvent('photo_access_sheet_view');
    return _showIllustrationSheet(
      sheetKey: _photoAccessSheet,
      title: AppStrings.allowPhotoAccess,
      subtitle: AppStrings.allowPhotoAccessSubtitle,
      imagePath: AppAssets.imgGalleryAccess,
      primaryTitle: AppStrings.allowAccess,
      secondaryTitle: AppStrings.notNow,
      onPrimaryTap: () async {
        LogEventManager.logClick(_photoAccessSheet, 'allow');
        Get.back();
        if (onAllow != null) {
          onAllow();
        } else {
          await openAppSettings();
        }
      },
    );
  }

  static Future<void> showNotificationPermission({VoidCallback? onAllow}) {
    LogEventManager.logEvent('notification_sheet_view');
    return _showIllustrationSheet(
      sheetKey: _notificationSheet,
      title: AppStrings.stayUpdated,
      subtitle: AppStrings.stayUpdatedSubtitle,
      imagePath: AppAssets.imgNotification,
      primaryTitle: AppStrings.allowNotification,
      secondaryTitle: AppStrings.notNow,
      onPrimaryTap: () async {
        LogEventManager.logClick(_notificationSheet, 'allow');
        Get.back();
        if (onAllow != null) {
          onAllow();
        } else {
          final status = await Permission.notification.request();
          if (status.isPermanentlyDenied) {
            await openAppSettings();
          }
        }
      },
    );
  }

  /// Asks for "Alarms & reminders" so reminders arrive at the exact time.
  static Future<void> showExactAlarmPermission({
    required VoidCallback onAllow,
  }) {
    LogEventManager.logEvent('exact_alarm_sheet_view');
    return _showIllustrationSheet(
      sheetKey: _exactAlarmSheet,
      title: AppStrings.remindersOnTime,
      subtitle: AppStrings.remindersOnTimeSubtitle,
      imagePath: AppAssets.imgNotification,
      primaryTitle: AppStrings.allowAccess,
      secondaryTitle: AppStrings.notNow,
      onPrimaryTap: () {
        LogEventManager.logEvent('exact_alarm_allow_click');
        Get.back();
        onAllow();
      },
    );
  }

  /// [sheetKey] prefixes the close / cancel click events
  /// (e.g. `photo_access_sheet` → `photo_access_sheet_close_click`).
  static Future<void> _showIllustrationSheet({
    required String sheetKey,
    required String title,
    required String subtitle,
    required String imagePath,
    required String primaryTitle,
    required String secondaryTitle,
    required VoidCallback onPrimaryTap,
  }) {
    return Get.bottomSheet(
      Container(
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
            SizedBox(height: 12.h),
            Stack(
              alignment: Alignment.center,
              children: [
                // Side padding keeps long (translated) titles clear of the ×.
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 34.r),
                  child: Center(
                    child: CommonText.text(
                      title: title,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {
                      LogEventManager.logClick(sheetKey, 'close');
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
            SizedBox(height: 6.h),
            CommonText.text(
              title: subtitle,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              textColor: AppColors.blackColor.withValues(alpha: 0.55),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 18.h),
            Image.asset(
              imagePath,
              width: 170.w,
              height: 150.h,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 20.h),
            CommonButton.primary(onTap: onPrimaryTap, title: primaryTitle),
            SizedBox(height: 10.h),
            GestureDetector(
              onTap: () {
                LogEventManager.logClick(sheetKey, 'cancel');
                Get.back();
              },
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 16.w),
                child: CommonText.text(
                  title: secondaryTitle,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  textColor: AppColors.blackColor.withValues(alpha: 0.55),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: AppColors.transparentColor,
    );
  }
}
