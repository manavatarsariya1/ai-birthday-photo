import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../services/log_event_manager.dart';
import '../theme/app_colors.dart';
import 'common_button.dart';
import 'common_text.dart';

/// Centered "done" popup in the app theme: gradient check badge, title,
/// message and one gradient button. Pops in with a small scale animation.
class SuccessDialog extends StatefulWidget {
  const SuccessDialog({
    super.key,
    this.title,
    required this.message,
    required this.buttonText,
    required this.analyticsKey,
  });

  /// Optional. When null / empty, [message] is shown large and dark instead.
  final String? title;
  final String message;
  final String buttonText;
  final String analyticsKey;

  static Future<void> show({
    String? title,
    required String message,
    required String buttonText,
    String analyticsKey = 'success_dialog',
  }) {
    LogEventManager.logEvent('${analyticsKey}_view');
    return Get.dialog<void>(
      SuccessDialog(
        title: title,
        message: message,
        buttonText: buttonText,
        analyticsKey: analyticsKey,
      ),
      barrierDismissible: true,
      barrierColor: AppColors.blackColor.withValues(alpha: 0.5),
    );
  }

  @override
  State<SuccessDialog> createState() => _SuccessDialogState();
}

class _SuccessDialogState extends State<SuccessDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  )..forward();

  late final Animation<double> _scale = Tween<double>(
    begin: 0.88,
    end: 1,
  ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutBack));

  late final Animation<double> _badge = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.25, 1, curve: Curves.elasticOut),
  );

  bool get _hasTitle => (widget.title ?? '').trim().isNotEmpty;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FadeTransition(
        opacity: _anim,
        child: ScaleTransition(
          scale: _scale,
          child: Material(
            color: AppColors.transparentColor,
            child: Container(
              width: 0.82.sw,
              padding: EdgeInsets.fromLTRB(22.w, 26.h, 22.w, 20.h),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(24.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryPink.withValues(alpha: 0.18),
                    blurRadius: 24.r,
                    offset: Offset(0, 8.h),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: _badge,
                    child: Container(
                      width: 76.r,
                      height: 76.r,
                      padding: EdgeInsets.all(6.r),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primaryPink.withValues(alpha: 0.12),
                      ),
                      child: Container(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.primaryGradient,
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 38.r,
                          color: AppColors.whiteColor,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  if (_hasTitle) ...[
                    CommonText.text(
                      title: widget.title!,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8.h),
                  ],
                  CommonText.text(
                    title: widget.message,
                    fontSize: _hasTitle ? 13.5 : 18,
                    fontWeight: _hasTitle ? FontWeight.w400 : FontWeight.w700,
                    textColor: _hasTitle
                        ? AppColors.blackColor.withValues(alpha: 0.6)
                        : AppColors.blackColor,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 20.h),
                  CommonButton.primary(
                    title: widget.buttonText,
                    onTap: () {
                      LogEventManager.logClick(widget.analyticsKey, 'ok');
                      Get.back();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
