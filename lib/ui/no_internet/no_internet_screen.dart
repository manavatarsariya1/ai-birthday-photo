import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/connectivity_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';

/// Blocks the app while there is no internet. There is no way back from
/// here: it closes by itself when [ConnectivityService] sees the
/// connection again (or when Try Again finds it).
class NoInternetScreen extends StatefulWidget {
  final VoidCallback? onTryAgain;

  const NoInternetScreen({super.key, this.onTryAgain});

  @override
  State<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen>
    with ScreenAnalyticsMixin<NoInternetScreen> {
  late final Worker _onlineWorker;
  bool _checking = false;
  bool _closed = false;

  @override
  String get analyticsScreenName => AnalyticsScreen.noInternet;

  @override
  void initState() {
    super.initState();
    ConnectivityService.isBlockerVisible = true;
    _onlineWorker = ever<bool>(ConnectivityService.isOnline, (online) {
      if (online) _close();
    });
    // Connection may have come back while this route was being pushed.
    if (ConnectivityService.isOnline.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _close());
    }
  }

  @override
  void dispose() {
    _onlineWorker.dispose();
    ConnectivityService.isBlockerVisible = false;
    super.dispose();
  }

  /// Removes this route even if something was pushed above it.
  void _close() {
    if (!mounted || _closed) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    _closed = true;
    final navigator = Navigator.of(context);
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  Future<void> _onTryAgain() async {
    if (_checking) return;
    LogEventManager.logEvent('no_internet_try_again_click');
    if (widget.onTryAgain != null) {
      widget.onTryAgain!();
      return;
    }
    setState(() => _checking = true);
    final online = await ConnectivityService.refresh();
    if (!mounted) return;
    setState(() => _checking = false);
    // Online → the worker closes the screen.
    if (!online) AppToast.showError(AppStrings.stillNoInternet);
  }

  @override
  Widget build(BuildContext context) {
    // System back does nothing here (it is still logged as a back event).
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 28.h),
            child: Column(
              children: [
                const Spacer(),
                Image.asset(
                  AppAssets.imgNoInternet,
                  width: 210.w,
                  height: 170.h,
                  fit: BoxFit.contain,
                ),
                SizedBox(height: 18.h),
                CommonText.text(
                  title: AppStrings.noInternetConnection,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  textColor: AppColors.blackColor,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 6.h),
                CommonText.text(
                  title: AppStrings.noInternetDesc,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.55),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                ),
                const Spacer(),
                CommonButton.primary(
                  onTap: _onTryAgain,
                  isLoading: _checking,
                  title: AppStrings.tryAgain,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
