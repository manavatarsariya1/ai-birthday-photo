import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_text.dart';

class UninstallThankYouScreen extends StatefulWidget {
  const UninstallThankYouScreen({super.key});

  @override
  State<UninstallThankYouScreen> createState() =>
      _UninstallThankYouScreenState();
}

class _UninstallThankYouScreenState extends State<UninstallThankYouScreen>
    with WidgetsBindingObserver, ScreenAnalyticsMixin<UninstallThankYouScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.uninstallThankYou;

  Timer? _redirectTimer;
  bool _openedSettings = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _redirectTimer = Timer(const Duration(seconds: 2), () async {
      _openedSettings = true;
      await openAppSettings();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _openedSettings && mounted) {
      _openedSettings = false;
      Get.offAllNamed(AppRoutes.home);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _redirectTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  AppAssets.imgThankYou,
                  width: 210.w,
                  height: 175.h,
                  fit: BoxFit.contain,
                ),
                SizedBox(height: 22.h),
                CommonText.text(
                  title: AppStrings.thankYouForTrying,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  textColor: AppColors.blackColor,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 10.h),
                CommonText.text(
                  title:
                      'We truly appreciate your feedback and\nhope to see you again soon.',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.55),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(5.w, 4.h, 5.w, 8.h),
          child: DynamicAdWidget(adLabel: ADLabelKey.uninstallThankYouNative),
        ),
      ),
    );
  }
}
