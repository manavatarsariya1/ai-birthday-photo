import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../theme/app_colors.dart';

class AppToast {
  // ==========================================
  // TOAST MESSAGES (Redirected to Snackbars)
  // ==========================================

  /// Show success snackbar
  static void showSuccess(String message) {
    showSuccessSnackbar("Success", message);
  }

  /// Show error snackbar
  static void showError(String message) {
    showErrorSnackbar("Error", message);
  }

  /// Show info/standard snackbar
  static void showInfo(String message) {
    showInfoSnackbar("Info", message);
  }

  /// Generic customizable toast helper -> Redirected to info snackbar
  static void show(String message, {Color? backgroundColor}) {
    showInfoSnackbar("Info", message);
  }

  // ==========================================
  // SNACKBAR MESSAGES (Get.snackbar)
  // ==========================================

  /// Show a professional, premium Get.snackbar for Success
  static void showSuccessSnackbar(String title, String message) {
    Fluttertoast.cancel();
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.blackColor.withValues(alpha: 0.85),
      textColor: AppColors.whiteColor,
      fontSize: 14.sp,
    );
  }

  /// Show a professional, premium Get.snackbar for Error
  static void showErrorSnackbar(String title, String message) {
    Fluttertoast.cancel();
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      // Same black toast as the rest of the app (no red).
      backgroundColor: AppColors.blackColor.withValues(alpha: 0.85),
      textColor: AppColors.whiteColor,
      fontSize: 14.sp,
    );
  }

  /// Show a professional, premium Get.snackbar for Info
  static void showInfoSnackbar(String title, String message) {
    Fluttertoast.cancel();
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: AppColors.blackColor.withValues(alpha: 0.85),
      textColor: AppColors.whiteColor,
      fontSize: 14.sp,
    );
  }
}
