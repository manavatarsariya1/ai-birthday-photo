import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../constant/app_assets.dart';
import '../constant/app_strings.dart';
import '../services/log_event_manager.dart';
import '../theme/app_colors.dart';
import 'common_text.dart';

enum BirthdayDialogType { delete, confirm, logout, success, nsfw }

/// Birthday "envelope" dialog used for delete / exit / leave-without-saving.
///
/// Layers (back to front):
///  1. full-width pink arch,
///  2. narrower blush card holding the hero image,
///  3. front pink pocket with a downward V-notch, title, message,
///     a full-width gradient button ([confirmText]) and a text button
///     below it ([cancelText]).
class CommonBirthdayDialog extends StatefulWidget {
  final BirthdayDialogType type;

  /// Kept for API compatibility; not shown.
  final String? tagText;
  final String title;
  final String message;

  /// Main gradient button.
  final String confirmText;

  /// Plain text button under the main one (optional).
  final String? cancelText;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;

  /// Optional async actions. When set, the tapped button shows a spinner and
  /// the dialog stays on screen until the work finishes; then the dialog
  /// closes itself and the returned callback (if any) runs, e.g. to open the
  /// next screen. Used instead of [onConfirm] / [onCancel] for that button.
  final Future<VoidCallback?> Function()? onConfirmAsync;
  final Future<VoidCallback?> Function()? onCancelAsync;

  /// True: system back / tapping outside never closes this dialog (only its
  /// buttons or ×). While an async action runs, back is always blocked.
  final bool blockBack;

  const CommonBirthdayDialog({
    super.key,
    required this.type,
    this.tagText,
    required this.title,
    required this.message,
    required this.confirmText,
    this.cancelText,
    required this.onConfirm,
    this.onCancel,
    this.onConfirmAsync,
    this.onCancelAsync,
    this.blockBack = false,
    this.analyticsKey,
    this.logButtonClicks = true,
  });

  /// Analytics prefix, e.g. `home_exit_dialog` → `home_exit_dialog_view`,
  /// `home_exit_dialog_confirm_click`. Defaults to the dialog type
  /// (`delete_dialog`, `nsfw_dialog`, …).
  final String? analyticsKey;

  /// False when the caller already logs its own confirm / cancel events
  /// (the dialog still logs its view and the × close).
  final bool logButtonClicks;

  static Future<T?> show<T>({
    required BirthdayDialogType type,
    String? tagText,
    required String title,
    required String message,
    required String confirmText,
    String? cancelText,
    required VoidCallback onConfirm,
    VoidCallback? onCancel,
    Future<VoidCallback?> Function()? onConfirmAsync,
    Future<VoidCallback?> Function()? onCancelAsync,
    bool blockBack = false,
    bool barrierDismissible = true,
    String? analyticsKey,
    bool logButtonClicks = true,
  }) {
    LogEventManager.logEvent('${analyticsKey ?? _sheetKey(type)}_view');
    return Get.dialog<T>(
      CommonBirthdayDialog(
        type: type,
        tagText: tagText,
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
        onConfirm: onConfirm,
        onCancel: onCancel,
        onConfirmAsync: onConfirmAsync,
        onCancelAsync: onCancelAsync,
        blockBack: blockBack,
        analyticsKey: analyticsKey,
        logButtonClicks: logButtonClicks,
      ),
      barrierDismissible: barrierDismissible && !blockBack,
      barrierColor: Colors.black.withValues(alpha: 0.5),
    );
  }

  /// Analytics key for [type], e.g. `delete_dialog` → events
  /// `delete_dialog_view`, `delete_dialog_confirm_click`, …
  static String _sheetKey(BirthdayDialogType type) {
    final snake = type.name.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (m) => '_${m[0]!.toLowerCase()}',
    );
    return '${snake}_dialog';
  }

  /// Backend rejected the photo (`errorCode: NSFW_IMAGE_DETECTED`).
  /// Uses our own short, translated copy — never the backend message.
  static Future<void> showNsfwPhoto() {
    return show<void>(
      type: BirthdayDialogType.nsfw,
      title: AppStrings.dlgNsfwTitle,
      message: AppStrings.dlgNsfwDesc,
      confirmText: AppStrings.dlgNsfwBtn,
      onConfirm: () {},
    );
  }

  @override
  State<CommonBirthdayDialog> createState() => _CommonBirthdayDialogState();
}

class _CommonBirthdayDialogState extends State<CommonBirthdayDialog>
    with SingleTickerProviderStateMixin {
  String get _analyticsKey =>
      widget.analyticsKey ?? CommonBirthdayDialog._sheetKey(widget.type);

  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  )..forward();

  late final Animation<double> _shellFade = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  );
  late final Animation<double> _shellScale = Tween<double>(begin: 0.92, end: 1)
      .animate(
        CurvedAnimation(
          parent: _anim,
          curve: const Interval(0.0, 0.7, curve: Curves.easeOutBack),
        ),
      );
  late final Animation<double> _heroFade = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.2, 0.7, curve: Curves.easeOut),
  );
  late final Animation<double> _heroDrop = Tween<double>(begin: -28, end: 0)
      .animate(
        CurvedAnimation(
          parent: _anim,
          curve: const Interval(0.2, 1.0, curve: Curves.easeOutBack),
        ),
      );

  // Envelope colours (from the design).
  static const Color _archTop = Color(0xFFFF9DEB);
  static const Color _archBottom = Color(0xFFFFC2F4);
  static const Color _pocket = Color(0xFFFFEAFB);
  static const Color _titleColor = Color(0xFF1A151A);
  static const Color _messageColor = Color(0xFF665E66);

  String get _heroImage {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return AppAssets.dialogDelete;
      case BirthdayDialogType.logout:
        return AppAssets.dialogExit;
      case BirthdayDialogType.nsfw:
        return AppAssets.dialogNsfw;
      case BirthdayDialogType.confirm:
      case BirthdayDialogType.success:
        return AppAssets.dialogAreYouSure;
    }
  }

  /// 'confirm' / 'cancel' while that button's async action runs.
  String? _loading;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Runs a button: async actions keep the dialog open with a spinner, then
  /// close it and run what they return; plain ones close first, then run.
  Future<void> _runButton({
    required String which,
    required Future<VoidCallback?> Function()? asyncAction,
    required VoidCallback? action,
  }) async {
    if (_loading != null) return;
    if (widget.logButtonClicks) {
      LogEventManager.logClick(_analyticsKey, which);
    }
    if (asyncAction == null) {
      Get.back();
      action?.call();
      return;
    }
    setState(() => _loading = which);
    VoidCallback? next;
    try {
      next = await asyncAction();
    } finally {
      _closeSelf();
    }
    next?.call();
  }

  /// Closes this dialog even if another popup (e.g. an ad loader or the
  /// credits sheet) is on top of it.
  void _closeSelf() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null) return;
    final nav = Navigator.of(context);
    if (route.isCurrent) {
      nav.pop();
    } else if (route.isActive) {
      nav.removeRoute(route);
    }
  }

  Widget _spinner(Color color, double s) => SizedBox(
    width: 22 * s,
    height: 22 * s,
    child: CircularProgressIndicator(strokeWidth: 2.4 * s, color: color),
  );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.blockBack && _loading == null,
      child: _buildDialog(context),
    );
  }

  Widget _buildDialog(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.transparentColor,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 20.h),
      child: FadeTransition(
        opacity: _shellFade,
        child: ScaleTransition(
          scale: _shellScale,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 364.w),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final s = w / 364.0;
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // LAYER 1: full-width pink arch.
                    Positioned(
                      top: 78 * s,
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(26 * s),
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [_archTop, _archBottom],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.22),
                              blurRadius: 28 * s,
                              offset: Offset(0, 12 * s),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // LAYER 2: narrower blush card behind the image.
                    Positioned(
                      top: 22 * s,
                      left: w * 0.11,
                      right: w * 0.11,
                      height: 150 * s,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(28 * s),
                          ),
                          gradient: const RadialGradient(
                            center: Alignment(0, 0.3),
                            radius: 1.0,
                            colors: [
                              Color(0xFFFFFFFF),
                              Color(0xFFFFF0FB),
                              Color(0xFFFFDDF6),
                            ],
                            stops: [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                    ),

                    // Hero image, dropping in.
                    Positioned(
                      top: 4 * s,
                      left: w * 0.12,
                      right: w * 0.12,
                      height: 150 * s,
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _anim,
                          builder: (context, child) => Opacity(
                            opacity: _heroFade.value,
                            child: Transform.translate(
                              offset: Offset(0, _heroDrop.value * s),
                              child: child,
                            ),
                          ),
                          child: Image.asset(
                            _heroImage,
                            fit: BoxFit.contain,
                            alignment: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),

                    // LAYER 3: front pocket with V-notch + content.
                    Padding(
                      padding: EdgeInsets.only(top: 132 * s),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            height: 30 * s,
                            child: CustomPaint(
                              painter: _VNotchPainter(
                                fill: _pocket,
                                strokeWidth: 3 * s,
                              ),
                            ),
                          ),
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                              20 * s,
                              14 * s,
                              20 * s,
                              18 * s,
                            ),
                            decoration: BoxDecoration(
                              color: _pocket,
                              borderRadius: BorderRadius.vertical(
                                bottom: Radius.circular(26 * s),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CommonText.text(
                                  title: widget.title,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  textColor: _titleColor,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 6 * s),
                                CommonText.text(
                                  title: widget.message,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w400,
                                  textColor: _messageColor,
                                  textAlign: TextAlign.center,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 22 * s),

                                // Main gradient button.
                                GestureDetector(
                                  onTap: () => _runButton(
                                    which: 'confirm',
                                    asyncAction: widget.onConfirmAsync,
                                    action: widget.onConfirm,
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    height: 48 * s,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      gradient: AppColors.primaryGradient,
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primaryPink
                                              .withValues(alpha: 0.3),
                                          blurRadius: 16 * s,
                                          offset: Offset(0, 7 * s),
                                        ),
                                      ],
                                    ),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16 * s,
                                    ),
                                    // Scale down so long labels show in full.
                                    child: _loading == 'confirm'
                                        ? _spinner(AppColors.whiteColor, s)
                                        : FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: CommonText.text(
                                              title: widget.confirmText,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              textColor: AppColors.whiteColor,
                                              maxLines: 1,
                                            ),
                                          ),
                                  ),
                                ),

                                // Text button below.
                                if (widget.cancelText != null)
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _runButton(
                                      which: 'cancel',
                                      asyncAction: widget.onCancelAsync,
                                      action: widget.onCancel,
                                    ),
                                    child: Container(
                                      width: double.infinity,
                                      padding: EdgeInsets.only(
                                        top: 16 * s,
                                        bottom: 4 * s,
                                      ),
                                      alignment: Alignment.center,
                                      child: _loading == 'cancel'
                                          ? _spinner(_titleColor, s)
                                          : FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: CommonText.text(
                                                title: widget.cancelText!,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                textColor: _titleColor,
                                                maxLines: 1,
                                              ),
                                            ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Close (×) — top-right of the image card, same style
                    // as the force-update dialog. Only closes the dialog
                    // (never runs confirm / cancel actions).
                    Positioned(
                      top: 30 * s,
                      right: w * 0.11 + 10 * s,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          // Busy: the action is already running.
                          if (_loading != null) return;
                          LogEventManager.logClick(_analyticsKey, 'close');
                          Get.back();
                        },
                        child: Container(
                          width: 28 * s,
                          height: 28 * s,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            size: 16 * s,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Top edge of the front pocket: a shallow downward "V" with a white rim.
class _VNotchPainter extends CustomPainter {
  final Color fill;
  final double strokeWidth;

  _VNotchPainter({required this.fill, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final top = h * 0.14;
    final dip = h * 0.9;

    final body = Path()
      ..moveTo(0, top)
      ..lineTo(w / 2, dip)
      ..lineTo(w, top)
      ..lineTo(w, h + 1)
      ..lineTo(0, h + 1)
      ..close();
    canvas.drawPath(body, Paint()..color = fill);

    final rim = Path()
      ..moveTo(0, top)
      ..lineTo(w / 2, dip)
      ..lineTo(w, top);
    canvas.drawPath(
      rim,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _VNotchPainter old) =>
      old.fill != fill || old.strokeWidth != strokeWidth;
}
