import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import '../services/revenue_cat_service.dart';
import '../theme/app_colors.dart';
import 'app_toast.dart';

/// One restore flow for the whole app (paywall + settings): blocking
/// loader → RevenueCat restore → a clear message. Repeat taps while a
/// restore runs are ignored.
class RestorePurchaseHelper {
  RestorePurchaseHelper._();

  static bool _busy = false;

  static bool get isBusy => _busy;

  /// Returns the outcome, or null when a restore is already running.
  static Future<PurchaseOutcome?> run() async {
    if (_busy) return null;
    _busy = true;
    var loaderOpen = false;
    try {
      loaderOpen = true;
      Get.dialog(
        const PopScope(canPop: false, child: _RestoreLoader()),
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.35),
      );
      final outcome = await RevenueCatService.restorePurchases();
      if (loaderOpen && (Get.isDialogOpen ?? false)) Get.back();
      loaderOpen = false;

      if (outcome.isSuccess) {
        AppToast.showSuccess(AppStrings.restorePurchaseSuccess);
      } else if (outcome.reason == 'nothing_to_restore') {
        AppToast.showInfo(AppStrings.noPurchasesToRestore);
      } else {
        AppToast.showError(AppStrings.restorePurchaseFailed);
      }
      return outcome;
    } finally {
      if (loaderOpen && (Get.isDialogOpen ?? false)) Get.back();
      _busy = false;
    }
  }
}

class _RestoreLoader extends StatelessWidget {
  const _RestoreLoader();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: EdgeInsets.all(22.r),
        decoration: BoxDecoration(
          color: AppColors.whiteColor,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: SizedBox(
          width: 32.r,
          height: 32.r,
          child: const CircularProgressIndicator(
            strokeWidth: 3,
            color: AppColors.primaryPink,
          ),
        ),
      ),
    );
  }
}
