import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import 'common_text.dart';

enum BirthdayDialogType { delete, confirm, logout, success }

class CommonBirthdayDialog extends StatefulWidget {
  final BirthdayDialogType type;
  final String? tagText;
  final String title;
  final String message;
  final String confirmText;
  final String? cancelText;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;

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
  });

  static Future<T?> show<T>({
    required BirthdayDialogType type,
    String? tagText,
    required String title,
    required String message,
    required String confirmText,
    String? cancelText,
    required VoidCallback onConfirm,
    VoidCallback? onCancel,
    bool barrierDismissible = true,
  }) {
    return Get.generalDialog<T>(
      barrierDismissible: barrierDismissible,
      barrierLabel: 'CommonBirthdayDialog',
      barrierColor: Colors.black.withValues(alpha: 0.52),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (context, animation, secondaryAnimation) {
        return CommonBirthdayDialog(
          type: type,
          tagText: tagText,
          title: title,
          message: message,
          confirmText: confirmText,
          cancelText: cancelText,
          onConfirm: onConfirm,
          onCancel: onCancel,
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    );
  }

  @override
  State<CommonBirthdayDialog> createState() => _CommonBirthdayDialogState();
}

class _CommonBirthdayDialogState extends State<CommonBirthdayDialog>
    with TickerProviderStateMixin {
  late final AnimationController _animController;
  late final AnimationController _loopController;
  late final Animation<double> _shellScale;
  late final Animation<double> _shellFade;
  late final Animation<Offset> _shellSlide;
  late final Animation<double> _heroDrop;
  late final Animation<double> _heroFade;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _shellFade = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _shellScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );
    _shellSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    _heroFade = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.18, 0.65, curve: Curves.easeOut),
    );
    _heroDrop = Tween<double>(begin: -38.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.18, 0.95, curve: Curves.easeOutBack),
      ),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    _loopController.dispose();
    super.dispose();
  }

  LinearGradient get _archGradient {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF7EB3), Color(0xFFFF9EC7), Color(0xFFFFD1E5)],
          stops: [0.0, 0.48, 1.0],
        );
      case BirthdayDialogType.confirm:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF99D6), Color(0xFFFFB3A7), Color(0xFFFFE0CF)],
          stops: [0.0, 0.52, 1.0],
        );
      case BirthdayDialogType.logout:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD796FF), Color(0xFFF3A6EF), Color(0xFFF9D4FA)],
          stops: [0.0, 0.50, 1.0],
        );
      case BirthdayDialogType.success:
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF8EE6), Color(0xFFFFB6EC), Color(0xFFE4F9EE)],
          stops: [0.0, 0.48, 1.0],
        );
    }
  }

  LinearGradient get _confirmButtonGradient {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return const LinearGradient(
          colors: [Color(0xFFFF176B), Color(0xFFFF4764), Color(0xFFFF783D)],
        );
      case BirthdayDialogType.confirm:
        return const LinearGradient(
          colors: [Color(0xFFFF12A4), Color(0xFFFF4A68), Color(0xFFFF8600)],
        );
      case BirthdayDialogType.logout:
        return const LinearGradient(
          colors: [Color(0xFFA83CF0), Color(0xFFE62998), Color(0xFFFF6B4A)],
        );
      case BirthdayDialogType.success:
        return const LinearGradient(
          colors: [Color(0xFF16A34A), Color(0xFF10B981)],
        );
    }
  }

  String get _defaultTagText {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return 'DELETE ITEM';
      case BirthdayDialogType.confirm:
        return 'ARE YOU SURE?';
      case BirthdayDialogType.logout:
        return 'EXIT APP';
      case BirthdayDialogType.success:
        return 'ALL DONE!';
    }
  }

  Color get _tagBgColor {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return const Color(0xFFFFF0F5);
      case BirthdayDialogType.confirm:
        return const Color(0xFFFFF1F8);
      case BirthdayDialogType.logout:
        return const Color(0xFFF9EFFF);
      case BirthdayDialogType.success:
        return const Color(0xFFECFDF5);
    }
  }

  Color get _tagTextColor {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return const Color(0xFFE11D5A);
      case BirthdayDialogType.confirm:
        return const Color(0xFFE61E8C);
      case BirthdayDialogType.logout:
        return const Color(0xFFA22BD9);
      case BirthdayDialogType.success:
        return const Color(0xFF15803D);
    }
  }

  String get _sceneSvg {
    switch (widget.type) {
      case BirthdayDialogType.delete:
        return _deleteSceneSvg;
      case BirthdayDialogType.confirm:
        return _confirmSceneSvg;
      case BirthdayDialogType.logout:
        return _logoutSceneSvg;
      case BirthdayDialogType.success:
        return _successSceneSvg;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.transparentColor,
      elevation: 0,
      insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
      child: FadeTransition(
        opacity: _shellFade,
        child: SlideTransition(
          position: _shellSlide,
          child: ScaleTransition(
            scale: _shellScale,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 364.w),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final s = constraints.maxWidth / 364.0;
                  return Padding(
                    padding: EdgeInsets.only(top: 44 * s),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // LAYER 1: Full-width pastel-pink outer arch
                        Positioned(
                          top: 52 * s,
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: _archGradient,
                              borderRadius: BorderRadius.circular(26 * s),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  blurRadius: 30 * s,
                                  offset: Offset(0, 14 * s),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // LAYER 2: Narrower blush inner card stage
                        Positioned(
                          top: 0,
                          left: constraints.maxWidth * 0.075,
                          width: constraints.maxWidth * 0.85,
                          height: 176 * s,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(28 * s),
                              ),
                              gradient: const RadialGradient(
                                center: Alignment(0, 0.2),
                                radius: 1.0,
                                colors: [
                                  Color(0xFFFFFFFF),
                                  Color(0xFFFFF2FC),
                                  Color(0xFFFFE1F8),
                                ],
                                stops: [0.0, 0.48, 1.0],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFD746A5)
                                      .withValues(alpha: 0.14),
                                  blurRadius: 20 * s,
                                  offset: Offset(0, 5 * s),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // HERO SCENE SVG (dropped in with staggered animation)
                        Positioned(
                          top: -72 * s,
                          left: -18 * s,
                          right: -18 * s,
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _animController,
                              builder: (context, child) {
                                return Opacity(
                                  opacity: _heroFade.value,
                                  child: Transform.translate(
                                    offset: Offset(0, _heroDrop.value * s),
                                    child: child,
                                  ),
                                );
                              },
                              child: _AnimatedHeroScene(
                                type: widget.type,
                                loopController: _loopController,
                                scale: s,
                              ),
                            ),
                          ),
                        ),

                        // LAYER 3: Front white-blush pocket body with V-notch
                        Padding(
                          padding: EdgeInsets.only(top: 128 * s),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                            // Downward V-Notch Rim
                            SizedBox(
                              width: double.infinity,
                              height: 32 * s,
                              child: SvgPicture.string(
                                _vNotchSvg,
                                fit: BoxFit.fill,
                              ),
                            ),

                            // Front Content Body
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.fromLTRB(
                                20 * s,
                                12 * s,
                                20 * s,
                                24 * s,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.vertical(
                                  bottom: Radius.circular(28 * s),
                                ),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFFFFFFF),
                                    Color(0xFFFFF5FC),
                                  ],
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Context Tag Pill
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12 * s,
                                      vertical: 3 * s,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _tagBgColor,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: CommonText.text(
                                      title: (widget.tagText ?? _defaultTagText)
                                          .toUpperCase(),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      textColor: _tagTextColor,
                                    ),
                                  ),
                                  SizedBox(height: 8 * s),

                                  // Title
                                  CommonText.text(
                                    title: widget.title,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    textColor: const Color(0xFF1A151A),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                  ),
                                  SizedBox(height: 8 * s),

                                  // Message
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6 * s,
                                    ),
                                    child: CommonText.text(
                                      title: widget.message,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                      textColor: const Color(0xFF665E66),
                                      textAlign: TextAlign.center,
                                      maxLines: 4,
                                    ),
                                  ),
                                  SizedBox(height: 20 * s),

                                  // Action Buttons Row
                                  Row(
                                    children: [
                                      if (widget.cancelText != null) ...[
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () {
                                              Get.back();
                                              widget.onCancel?.call();
                                            },
                                            child: Container(
                                              height: 46 * s,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFF0F8),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFF7CDE6),
                                                  width: 1.4,
                                                ),
                                              ),
                                              child: CommonText.text(
                                                title: widget.cancelText!,
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                textColor:
                                                    const Color(0xFF6B5364),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 10 * s),
                                      ],
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () {
                                            Get.back();
                                            widget.onConfirm();
                                          },
                                          child: Container(
                                            height: 46 * s,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              gradient: _confirmButtonGradient,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFFFF246C)
                                                      .withValues(alpha: 0.25),
                                                  blurRadius: 14 * s,
                                                  offset: Offset(0, 6 * s),
                                                ),
                                              ],
                                            ),
                                            child: CommonText.text(
                                              title: widget.confirmText,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              textColor: AppColors.whiteColor,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        ),

                        // Close (×) button tucked inside top-right corner of Layer 2
                        Positioned(
                          top: 10 * s,
                          right: constraints.maxWidth * 0.075 + 10 * s,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => Get.back(),
                            child: Container(
                              width: 32 * s,
                              height: 32 * s,
                              decoration: const BoxDecoration(
                                color: Color(0xFFF8D7EC),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                size: 16 * s,
                                color: const Color(0xFF1C161B),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedHeroScene extends StatelessWidget {
  final BirthdayDialogType type;
  final AnimationController loopController;
  final double scale;

  const _AnimatedHeroScene({
    required this.type,
    required this.loopController,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    final w = 400 * scale;
    final h = 232 * scale;

    return SizedBox(
      width: w,
      height: h,
      child: AnimatedBuilder(
        animation: loopController,
        builder: (context, _) {
          final t = loopController.value;
          switch (type) {
            case BirthdayDialogType.delete:
              return _buildDeleteScene(t, w, h);
            case BirthdayDialogType.confirm:
              return _buildConfirmScene(t, w, h);
            case BirthdayDialogType.logout:
              return _buildLogoutScene(t, w, h);
            case BirthdayDialogType.success:
              return _buildSuccessScene(t, w, h);
          }
        },
      ),
    );
  }

  Widget _buildDeleteScene(double t, double w, double h) {
    // Cake slice arcs from (-46, -6) -> (-10, -24) -> (1, 18) into the bin
    double dx, dy, rotDeg, opacity;
    if (t < 0.22) {
      final p = t / 0.22;
      dx = -46 + 14 * p;
      dy = -6 - 20 * p;
      rotDeg = -22 + 12 * p;
      opacity = p;
    } else if (t < 0.54) {
      final p = (t - 0.22) / 0.32;
      dx = -32 + 22 * p;
      dy = -26 + 2 * p;
      rotDeg = -10 + 16 * p;
      opacity = 1.0;
    } else if (t < 0.82) {
      final p = (t - 0.54) / 0.28;
      dx = -10 + 10 * p;
      dy = -24 + 32 * p;
      rotDeg = 6 + 10 * p;
      opacity = 1.0;
    } else {
      final p = (t - 0.82) / 0.18;
      dx = 1 * p;
      dy = 8 + 10 * p;
      rotDeg = 16 + 6 * p;
      opacity = (1.0 - p).clamp(0.0, 1.0);
    }

    // Lid bounce: -14deg -> -38deg -> -14deg
    final lidWave = math.sin(t * math.pi);
    final lidAngle = (-14 - 24 * lidWave) * math.pi / 180;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SvgPicture.string(_deleteStaticSvg, width: w, height: h),
        // Animated Cake Slice
        Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(dx * scale, dy * scale),
            child: Transform.rotate(
              angle: rotDeg * math.pi / 180,
              alignment: const Alignment(0.37, 0.14),
              child: SvgPicture.string(_deleteSliceSvg, width: w, height: h),
            ),
          ),
        ),
        // Animated Dustbin Lid
        Transform.rotate(
          angle: lidAngle,
          alignment: const Alignment(0.42, 0.24),
          child: SvgPicture.string(_deleteLidSvg, width: w, height: h),
        ),
      ],
    );
  }

  Widget _buildConfirmScene(double t, double w, double h) {
    // Slow gentle left-right-left ponder tilt
    final wave = math.sin(t * 2 * math.pi);
    final angle = (3.0 * wave) * math.pi / 180;
    final dy = -3.0 * (0.5 - 0.5 * math.cos(t * 2 * math.pi));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SvgPicture.string(_confirmStaticSvg, width: w, height: h),
        Transform.translate(
          offset: Offset(0, dy * scale),
          child: Transform.rotate(
            angle: angle,
            alignment: const Alignment(-0.34, 0.65),
            child: SvgPicture.string(_confirmGuySvg, width: w, height: h),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutScene(double t, double w, double h) {
    // Guy walks towards the open door with gentle step bounce
    final walkX = (t < 0.75)
        ? -3.0 + 15.0 * (t / 0.75)
        : 12.0 - 15.0 * ((t - 0.75) / 0.25);
    final stepY = -2.5 * math.sin(t * 4 * math.pi).abs();

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SvgPicture.string(_logoutStaticSvg, width: w, height: h),
        Transform.translate(
          offset: Offset(walkX * scale, stepY * scale),
          child: SvgPicture.string(_logoutGuySvg, width: w, height: h),
        ),
      ],
    );
  }

  Widget _buildSuccessScene(double t, double w, double h) {
    // Dancing/cheering guy jumps + party popper kicks
    final jumpWave = math.sin(t * 2 * math.pi).abs();
    final guyY = -7.0 * jumpWave;
    final guyAngle = (3.0 * math.sin(t * 2 * math.pi)) * math.pi / 180;
    final popperAngle = (8.0 * math.sin(t * 2 * math.pi)) * math.pi / 180;
    final popperScale = 1.0 + 0.07 * math.sin(t * 2 * math.pi);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SvgPicture.string(_successStaticSvg, width: w, height: h),
        Transform.rotate(
          angle: popperAngle,
          alignment: const Alignment(-0.56, 0.54),
          child: Transform.scale(
            scale: popperScale,
            alignment: const Alignment(-0.56, 0.54),
            child: SvgPicture.string(_successPopperSvg, width: w, height: h),
          ),
        ),
        Transform.translate(
          offset: Offset(0, guyY * scale),
          child: Transform.rotate(
            angle: guyAngle,
            alignment: const Alignment(0.43, 0.65),
            child: SvgPicture.string(_successGuySvg, width: w, height: h),
          ),
        ),
      ],
    );
  }
}

const String _vNotchSvg = '''
<svg viewBox="0 0 364 32" preserveAspectRatio="none" xmlns="http://www.w3.org/2000/svg">
  <path d="M 0,4 L 182,29 L 364,4 L 364,32 L 0,32 Z" fill="#ffffff" />
  <path d="M 0,4 L 182,29 L 364,4" fill="none" stroke="#ffffff" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round" opacity="0.95" />
</svg>
''';

const String _deleteSceneSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="delAura" cx="50%" cy="62%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.95" />
      <stop offset="68%" stop-color="#ffd6e8" stop-opacity="0.38" />
      <stop offset="100%" stop-color="#ffd6e8" stop-opacity="0" />
    </radialGradient>
    <linearGradient id="delCakeBot" x1="100" y1="154" x2="206" y2="210" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff8bc5" />
      <stop offset="55%" stop-color="#f23592" />
      <stop offset="100%" stop-color="#ba1464" />
    </linearGradient>
    <linearGradient id="delCakeTop" x1="118" y1="122" x2="188" y2="158" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ffb3db" />
      <stop offset="100%" stop-color="#f2499d" />
    </linearGradient>
    <linearGradient id="delBinBody" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff5b8d" />
      <stop offset="55%" stop-color="#e81b63" />
      <stop offset="100%" stop-color="#a80a43" />
    </linearGradient>
    <linearGradient id="delBinLid" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#ff94b8" />
      <stop offset="100%" stop-color="#ef266b" />
    </linearGradient>
    <linearGradient id="delHatGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff66b5" />
      <stop offset="100%" stop-color="#ff8533" />
    </linearGradient>
    <linearGradient id="delGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="122" ry="58" fill="url(#delAura)" />
  <path d="M68 88 Q200 112 332 88" stroke="#f092c2" stroke-width="1.8" stroke-linecap="round" fill="none" />
  <polygon points="88,92 106,95 95,112" fill="#ff4d94" />
  <polygon points="118,97 136,99 126,116" fill="#ffc23d" />
  <polygon points="150,100 168,101 159,118" fill="#ff7a59" />
  <polygon points="232,101 250,100 241,118" fill="#c060f5" />
  <polygon points="264,99 282,97 274,116" fill="#ffc23d" />
  <polygon points="294,95 312,92 305,112" fill="#ff4d94" />
  <g transform="translate(88, 178) rotate(-18) scale(0.56)">
    <path d="M0 -32 L26 28 C12 35, -12 35, -26 28 Z" fill="url(#delHatGrad)" stroke="#ffe28a" stroke-width="1.4" stroke-linejoin="round" />
    <path d="M-11 -4 L14 8 L17 16 L-14 4 Z" fill="url(#delGold)" opacity="0.9" />
    <circle cx="-18" cy="29" r="5" fill="url(#delGold)" />
    <circle cx="0" cy="33" r="5.5" fill="url(#delGold)" />
    <circle cx="18" cy="29" r="5" fill="url(#delGold)" />
    <circle cx="0" cy="-34" r="8" fill="url(#delGold)" />
  </g>
  <ellipse cx="154" cy="206" rx="64" ry="12.5" fill="#fff0c9" stroke="#e5a93c" stroke-width="1.5" />
  <path d="M104 162 L104 198 C104 209, 204 209, 204 198 L204 162 Z" fill="url(#delCakeBot)" />
  <ellipse cx="154" cy="162" rx="50" ry="12.5" fill="#fff9fd" />
  <path d="M104 162 C104 174, 113 177, 119 169 C125 180, 136 180, 142 170 C148 181, 160 181, 166 170 C172 180, 183 180, 189 169 C195 177, 204 174, 204 162 C188 171, 120 171, 104 162 Z" fill="#ffffff" />
  <path d="M120 128 L120 158 C120 166, 188 166, 188 158 L188 128 Z" fill="url(#delCakeTop)" />
  <ellipse cx="154" cy="128" rx="34" ry="9" fill="#ffffff" />
  <path d="M120 128 C120 138, 127 140, 133 134 C139 142, 147 142, 154 135 C161 142, 169 142, 175 134 C181 140, 188 138, 188 128 C177 135, 131 135, 120 128 Z" fill="#ffffff" />
  <circle cx="134" cy="127" r="3.2" fill="#ff2a7a" />
  <circle cx="174" cy="127" r="3.2" fill="#ff2a7a" />
  <circle cx="146" cy="131" r="2" fill="#38bdf8" />
  <circle cx="154" cy="132" r="2" fill="#facc15" />
  <circle cx="163" cy="131" r="2" fill="#22c55e" />
  <rect x="139" y="104" width="5" height="23" rx="2.3" fill="#ffffff" stroke="#ff66b2" stroke-width="0.9" />
  <path d="M139 110 L144 113 M139 117 L144 120" stroke="#ff2e93" stroke-width="1.5" />
  <path d="M141.5 91 C145 96, 145 102, 141.5 104 C138 102, 138 96, 141.5 91 Z" fill="#ffb703" />
  <ellipse cx="141.5" cy="100" rx="1.3" ry="2.6" fill="#fffce0" />
  <rect x="151.5" y="98" width="5.2" height="29" rx="2.3" fill="#ffffff" stroke="#ff66b2" stroke-width="0.9" />
  <path d="M151.5 105 L156.7 108 M151.5 112 L156.7 115 M151.5 119 L156.7 122" stroke="#ff2e93" stroke-width="1.5" />
  <path d="M154.1 85 C157.8 90, 157.8 96, 154.1 98 C150.4 96, 150.4 90, 154.1 85 Z" fill="#ffb703" />
  <ellipse cx="154.1" cy="94" rx="1.4" ry="2.8" fill="#fffce0" />
  <rect x="164" y="104" width="5" height="23" rx="2.3" fill="#ffffff" stroke="#ff66b2" stroke-width="0.9" />
  <path d="M164 110 L169 113 M164 117 L169 120" stroke="#ff2e93" stroke-width="1.5" />
  <path d="M166.5 91 C170 96, 170 102, 166.5 104 C163 102, 163 96, 166.5 91 Z" fill="#ffb703" />
  <ellipse cx="166.5" cy="100" rx="1.3" ry="2.6" fill="#fffce0" />
  <path d="M198 134 Q236 86 274 128" stroke="#ff4d94" stroke-width="2.4" stroke-dasharray="5 5" stroke-linecap="round" fill="none" opacity="0.78" />
  <g transform="translate(274, 128)">
    <path d="M-16 4 L16 -5 L16 12 L-16 18 Z" fill="#ff73b8" stroke="#ffffff" stroke-width="1.4" stroke-linejoin="round" />
    <path d="M-16 9 L16 1" stroke="#fff4fa" stroke-width="3" />
    <path d="M-16 13.5 L16 6.5" stroke="#ff3c96" stroke-width="2" />
    <path d="M-16 4 L1 -10 L16 -5 Z" fill="#ffffff" stroke="#ffd1e8" stroke-width="1" stroke-linejoin="round" />
    <circle cx="3" cy="-8.5" r="4.2" fill="#ff175c" />
    <circle cx="1.8" cy="-9.8" r="1.2" fill="#ffffff" opacity="0.8" />
    <path d="M4 -12 Q7 -16 10 -15" stroke="#16a34a" stroke-width="1.5" stroke-linecap="round" fill="none" />
  </g>
  <ellipse cx="276" cy="204" rx="28" ry="5.5" fill="#b31b5e" opacity="0.2" />
  <g transform="translate(276, 166)">
    <g transform="translate(0, -22) rotate(-22)">
      <rect x="-24" y="-4.5" width="48" height="9" rx="4.5" fill="url(#delBinLid)" stroke="#ffe2ee" stroke-width="1.3" />
      <path d="M-8.5 -4.5 C-8.5 -11.5, 8.5 -11.5, 8.5 -4.5" stroke="#ef266b" stroke-width="3.4" stroke-linecap="round" fill="none" />
    </g>
    <path d="M-21 -15 L21 -15 L17 31 C16.6 35, 13 38, 8.5 38 L-8.5 38 C-13 38, -16.6 35, -17 31 Z" fill="url(#delBinBody)" stroke="#ffb3cf" stroke-width="1.3" />
    <line x1="-8" y1="-5" x2="-6.5" y2="27" stroke="#ffffff" stroke-width="2.8" stroke-linecap="round" opacity="0.92" />
    <line x1="0" y1="-5" x2="0" y2="27" stroke="#ffffff" stroke-width="2.8" stroke-linecap="round" opacity="0.92" />
    <line x1="8" y1="-5" x2="6.5" y2="27" stroke="#ffffff" stroke-width="2.8" stroke-linecap="round" opacity="0.92" />
  </g>
  <path d="M196 54 C197.5 61, 199 63, 206 64.5 C199 66, 197.5 68, 196 75 C194.5 68, 193 66, 186 64.5 C193 63, 194.5 61, 196 54 Z" fill="#ffcf33" />
  <circle cx="316" cy="126" r="3" fill="#ffcf33" />
  <circle cx="80" cy="130" r="2.8" fill="#ff5ca8" />
</svg>
''';

const String _confirmSceneSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="cnfAura" cx="50%" cy="62%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.95" />
      <stop offset="68%" stop-color="#ffe2d4" stop-opacity="0.38" />
      <stop offset="100%" stop-color="#ffe2d4" stop-opacity="0" />
    </radialGradient>
    <linearGradient id="cnfBoardBody" x1="184" y1="126" x2="296" y2="206" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff6cb5" />
      <stop offset="55%" stop-color="#e82688" />
      <stop offset="100%" stop-color="#b01062" />
    </linearGradient>
    <linearGradient id="cnfBoardScreen" x1="196" y1="138" x2="284" y2="196" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#fff8fc" />
      <stop offset="100%" stop-color="#ffe0f2" />
    </linearGradient>
    <linearGradient id="cnfBadgeGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff12a4" />
      <stop offset="55%" stop-color="#ff4e62" />
      <stop offset="100%" stop-color="#ff8a00" />
    </linearGradient>
    <linearGradient id="cnfHatGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff66b5" />
      <stop offset="100%" stop-color="#ff882e" />
    </linearGradient>
    <linearGradient id="cnfGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="122" ry="58" fill="url(#cnfAura)" />
  <path d="M96 86 C104 74, 118 78, 114 89 C110 96, 120 100, 126 92" stroke="#ffb830" stroke-width="2.6" stroke-linecap="round" fill="none" />
  <path d="M298 76 C306 66, 318 70, 314 80 C310 87, 320 91, 326 83" stroke="#ff5ea8" stroke-width="2.4" stroke-linecap="round" fill="none" />
  <path d="M286 96 V80 L296 77 V93" stroke="#ff529c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none" />
  <circle cx="283.5" cy="96" r="2.8" fill="#ff529c" />
  <circle cx="293.5" cy="93" r="2.8" fill="#ff529c" />
  <ellipse cx="242" cy="204" rx="58" ry="8" fill="#b31b5e" opacity="0.16" />
  <g transform="translate(274, 152) rotate(12)">
    <rect x="-22" y="-26" width="44" height="52" rx="6" fill="#ffffff" stroke="#ffd2ea" stroke-width="1.4" />
    <rect x="-17" y="-20" width="34" height="32" rx="3" fill="#ffe6f5" />
    <path d="M0 -11 L2.5 -5 L9 -4.2 L4.2 0 L5.4 6.5 L0 3.2 L-5.4 6.5 L-4.2 0 L-9 -4.2 L-2.5 -5 Z" fill="#ffb830" />
  </g>
  <rect x="184" y="130" width="106" height="72" rx="14" fill="url(#cnfBoardBody)" stroke="#ffd6ec" stroke-width="1.5" />
  <g transform="translate(186, 130) rotate(-14)">
    <rect x="0" y="-16" width="102" height="16" rx="5" fill="#ff2e8d" stroke="#ffe2f0" stroke-width="1.2" />
    <polygon points="14,-16 26,-16 18,0 6,0" fill="#ffffff" />
    <polygon points="40,-16 52,-16 44,0 32,0" fill="#ffffff" />
    <polygon points="66,-16 78,-16 70,0 58,0" fill="#ffffff" />
    <polygon points="90,-16 99,-16 92,0 82,0" fill="#ffffff" />
  </g>
  <rect x="194" y="140" width="86" height="52" rx="8" fill="url(#cnfBoardScreen)" />
  <path d="M228 164 L230 174 H244 L246 164 Z" fill="#ff73b8" />
  <path d="M226 164 C226 157, 232 153, 237 153 C242 153, 248 157, 248 164 Z" fill="#ffffff" stroke="#ff99cc" stroke-width="1" />
  <circle cx="237" cy="151.5" r="2.6" fill="#ff2674" />
  <rect x="204" y="180" width="66" height="4.5" rx="2.2" fill="#f7c6e0" />
  <rect x="204" y="180" width="38" height="4.5" rx="2.2" fill="url(#cnfBadgeGrad)" />
  <circle cx="242" cy="182.2" r="4" fill="#ffffff" stroke="#ff2e8d" stroke-width="2" />
  <g transform="translate(274, 102) rotate(18) scale(0.58)">
    <path d="M0 -30 L26 28 C12 35, -12 35, -26 28 Z" fill="url(#cnfHatGrad)" stroke="#ffe28a" stroke-width="1.4" stroke-linejoin="round" />
    <path d="M-10 -5 L13 7 L16 15 L-13 3 Z" fill="url(#cnfGold)" opacity="0.92" />
    <circle cx="-18" cy="29" r="5" fill="url(#cnfGold)" />
    <circle cx="0" cy="33" r="5.5" fill="url(#cnfGold)" />
    <circle cx="18" cy="29" r="5" fill="url(#cnfGold)" />
    <circle cx="0" cy="-32" r="8" fill="url(#cnfGold)" />
  </g>
  <ellipse cx="132" cy="198" rx="18" ry="4.2" fill="#a82068" opacity="0.18" />
  <g transform="translate(132, 161)">
    <path d="M-4 17 L-5 33" stroke="#6d3564" stroke-width="4" stroke-linecap="round" />
    <path d="M4 17 L5 33" stroke="#6d3564" stroke-width="4" stroke-linecap="round" />
    <ellipse cx="-6.5" cy="34" rx="4.2" ry="2.2" fill="#ff3c8e" />
    <ellipse cx="6.5" cy="34" rx="4.2" ry="2.2" fill="#ff3c8e" />
    <rect x="-10" y="0" width="20" height="20" rx="8.5" fill="url(#cnfBadgeGrad)" />
    <path d="M-9 7 Q-15 13 -9 17" stroke="#ffe0c8" stroke-width="3.6" stroke-linecap="round" fill="none" />
    <circle cx="0" cy="-11" r="11.5" fill="#ffe0c8" stroke="#f0b692" stroke-width="1" />
    <circle cx="-3" cy="-12.5" r="1.5" fill="#2c1d26" />
    <circle cx="4.2" cy="-12.5" r="1.5" fill="#2c1d26" />
    <path d="M-1.5 -6.5 Q1 -8 3.5 -6.5" stroke="#9e5a48" stroke-width="1.4" stroke-linecap="round" fill="none" />
    <circle cx="-6.5" cy="-9.5" r="1.8" fill="#ff96b8" opacity="0.6" />
    <circle cx="7" cy="-9.5" r="1.8" fill="#ff96b8" opacity="0.6" />
    <path d="M-1 -35 L8.5 -19 L-10.5 -19 Z" fill="url(#cnfHatGrad)" stroke="#ffe599" stroke-width="1" stroke-linejoin="round" />
    <path d="M-5 -26 L5 -24" stroke="#ffd24c" stroke-width="1.7" />
    <circle cx="-1" cy="-36.5" r="3.2" fill="url(#cnfGold)" />
    <path d="M9 8 Q14 0 6.5 -4" stroke="#ffe0c8" stroke-width="3.6" stroke-linecap="round" fill="none" />
    <circle cx="6" cy="-4.5" r="2.8" fill="#ffe0c8" />
  </g>
  <circle cx="151" cy="122" r="2.6" fill="#ffffff" stroke="#ff5aa0" stroke-width="1.2" />
  <circle cx="159" cy="112" r="3.8" fill="#ffffff" stroke="#ff5aa0" stroke-width="1.2" />
  <circle cx="172" cy="95" r="15" fill="url(#cnfBadgeGrad)" stroke="#ffffff" stroke-width="2" />
  <path d="M168.5 91.5 C168.5 89, 170.2 87.5, 172.4 87.5 C174.6 87.5, 176.2 88.8, 176.2 90.9 C176.2 92.6, 175.2 93.5, 173.6 94.4 C172.4 95.1, 172.1 95.8, 172.1 97.2" stroke="#ffffff" stroke-width="2.4" stroke-linecap="round" fill="none" />
  <circle cx="172.1" cy="101.2" r="1.6" fill="#ffffff" />
  <path d="M224 58 C225.2 65, 227 67, 234 68 C227 69, 225.2 71, 224 78 C222.8 71, 221 69, 214 68 C221 67, 222.8 65, 224 58 Z" fill="#ffcf33" />
  <circle cx="92" cy="138" r="2.8" fill="#ffcf33" />
  <circle cx="320" cy="154" r="2.8" fill="#ff52ab" />
</svg>
''';

const String _logoutSceneSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="logAura" cx="50%" cy="62%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.95" />
      <stop offset="68%" stop-color="#efd6ff" stop-opacity="0.38" />
      <stop offset="100%" stop-color="#efd6ff" stop-opacity="0" />
    </radialGradient>
    <radialGradient id="logBalOrchid" cx="35%" cy="28%" r="68%">
      <stop offset="0%" stop-color="#f8ebff" />
      <stop offset="30%" stop-color="#cf78f0" />
      <stop offset="72%" stop-color="#963bc2" />
      <stop offset="100%" stop-color="#6d2294" />
    </radialGradient>
    <linearGradient id="logGiftPurple" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#c972ff" />
      <stop offset="100%" stop-color="#8428c7" />
    </linearGradient>
    <linearGradient id="logGiftPink" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff7ac4" />
      <stop offset="100%" stop-color="#d92184" />
    </linearGradient>
    <linearGradient id="logDoorFrame" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#b95ef2" />
      <stop offset="55%" stop-color="#e3369b" />
      <stop offset="100%" stop-color="#ff6e40" />
    </linearGradient>
    <linearGradient id="logDoorGlow" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff8d6" />
      <stop offset="100%" stop-color="#ffd5f0" />
    </linearGradient>
    <linearGradient id="logGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="122" ry="58" fill="url(#logAura)" />
  <path d="M104 114 C102 134, 114 146, 124 162" stroke="#a35cc9" stroke-width="1.4" stroke-linecap="round" opacity="0.82" />
  <ellipse cx="102" cy="88" rx="19" ry="25" transform="rotate(-12 102 88)" fill="url(#logBalOrchid)" />
  <path d="M104.5 111 L108.5 116 Q105 117.5 101.5 116 Z" fill="#6d2294" />
  <ellipse cx="144" cy="202" rx="54" ry="8" fill="#8222a8" opacity="0.16" />
  <rect x="98" y="158" width="68" height="42" rx="8" fill="url(#logGiftPurple)" stroke="#ebd1ff" stroke-width="1.2" />
  <rect x="94" y="150" width="76" height="12" rx="5" fill="#d994ff" stroke="#f5e3ff" stroke-width="1.2" />
  <rect x="126" y="150" width="12" height="50" fill="url(#logGold)" />
  <rect x="98" y="175" width="68" height="9" fill="url(#logGold)" opacity="0.92" />
  <g transform="translate(148, 134) rotate(8)">
    <rect x="-24" y="-12" width="48" height="32" rx="6" fill="url(#logGiftPink)" stroke="#ffd6ec" stroke-width="1.2" />
    <rect x="-27" y="-18" width="54" height="10" rx="4" fill="#ff9bd4" stroke="#ffe8f5" stroke-width="1.1" />
    <rect x="-5" y="-18" width="10" height="38" fill="#ffffff" opacity="0.92" />
    <path d="M0 -18 C-14 -32, -22 -18, -4 -18 Z" fill="#ffd24c" />
    <path d="M0 -18 C14 -32, 22 -18, 4 -18 Z" fill="#ffd24c" />
    <circle cx="0" cy="-18" r="3.5" fill="#fff2b2" />
  </g>
  <g transform="translate(178, 194) rotate(-14)">
    <polygon points="-14,-4 12,-9 12,5 -14,2" fill="#ffc23d" stroke="#fff2b2" stroke-width="1" stroke-linejoin="round" />
    <path d="M-6,-5 L-2,3 M2,-7 L6,4" stroke="#ff3c96" stroke-width="2" />
    <circle cx="-15" cy="-1" r="3" fill="#ff3c96" />
  </g>
  <ellipse cx="266" cy="196" rx="48" ry="4.8" fill="#8222a8" opacity="0.16" />
  <g transform="translate(270, 128)">
    <path d="M3 66 L3 15 C3 6.8, 9.8 0, 18 0 L28 0 C36.2 0, 43 6.8, 43 15 L43 66 Z" fill="url(#logDoorGlow)" stroke="url(#logDoorFrame)" stroke-width="2.4" />
    <path d="M22 2 L41 8 L41 62 L22 66 Z" fill="url(#logDoorFrame)" opacity="0.92" />
    <circle cx="27" cy="35" r="2.2" fill="#fff3b8" />
    <path d="M8.5 33 H17.5 M14 29.5 L18 33 L14 36.5" stroke="#d92b8e" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" fill="none" />
  </g>
  <g transform="translate(232, 161)">
    <path d="M-3 17 L-8 31" stroke="#5b3473" stroke-width="3.8" stroke-linecap="round" />
    <path d="M3.5 17 L10 30" stroke="#5b3473" stroke-width="3.8" stroke-linecap="round" />
    <ellipse cx="-9" cy="31.5" rx="4" ry="2" fill="#e62995" />
    <ellipse cx="11.5" cy="30.5" rx="4" ry="2" fill="#e62995" />
    <rect x="-8" y="1" width="16" height="18" rx="7" fill="url(#logDoorFrame)" />
    <circle cx="0" cy="-8.5" r="10" fill="#ffe0c8" stroke="#eeb490" stroke-width="1" />
    <circle cx="4.2" cy="-9.5" r="1.4" fill="#2c1d26" />
    <path d="M2.8 -5.2 Q5.5 -4 7 -5.8" stroke="#9e5a48" stroke-width="1.3" stroke-linecap="round" fill="none" />
    <circle cx="1.2" cy="-6.8" r="1.6" fill="#ff96b8" opacity="0.6" />
    <path d="M-1 -29.5 L7.5 -16 L-8.5 -16 Z" fill="#ff3c96" stroke="#ffe599" stroke-width="1" stroke-linejoin="round" />
    <path d="M-4 -22 L4 -20" stroke="#ffd24c" stroke-width="1.7" />
    <circle cx="-1" cy="-31" r="2.8" fill="url(#logGold)" />
    <path d="M5.5 7 L17 9" stroke="#ffe0c8" stroke-width="3.6" stroke-linecap="round" />
    <g transform="translate(23.5, 6)">
      <ellipse cx="0" cy="5.5" rx="10" ry="2.5" fill="#ffe8a8" stroke="#d99a26" stroke-width="0.8" />
      <rect x="-7.5" y="-3" width="15" height="8.5" rx="2.2" fill="#ff66b2" />
      <path d="M-7.5 -1 Q-3.8 1.8 0 -1 Q3.8 1.8 7.5 -1 L7.5 -3 L-7.5 -3 Z" fill="#ffffff" />
      <rect x="-1.1" y="-8.5" width="2.2" height="5.5" rx="1" fill="#ffffff" stroke="#ff3399" stroke-width="0.5" />
      <path d="M0 -13 C1.9 -10.8, 1.9 -9, 0 -8.5 C-1.9 -9, -1.9 -10.8, 0 -13 Z" fill="#ffb703" />
    </g>
  </g>
  <path d="M168 62 C169.5 69, 171 71, 178 72.5 C171 74, 169.5 76, 168 83 C166.5 76, 165 74, 158 72.5 C165 71, 166.5 69, 168 62 Z" fill="#ffcf33" />
  <path d="M254 74 C255 80, 256.5 81.5, 262.5 82.5 C256.5 83.5, 255 85, 254 91 C253 85, 251.5 83.5, 245.5 82.5 C251.5 81.5, 253 80, 254 74 Z" fill="#c052e8" />
  <circle cx="322" cy="112" r="2.8" fill="#ffcf33" />
</svg>
''';

const String _successSceneSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="sucAura" cx="50%" cy="60%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.96" />
      <stop offset="65%" stop-color="#d8fae6" stop-opacity="0.4" />
      <stop offset="100%" stop-color="#ffd9f4" stop-opacity="0" />
    </radialGradient>
    <linearGradient id="sucVideoFrame" x1="126" y1="106" x2="246" y2="196" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff2696" />
      <stop offset="52%" stop-color="#ff5e6c" />
      <stop offset="100%" stop-color="#ff9924" />
    </linearGradient>
    <linearGradient id="sucScreenBg" x1="138" y1="118" x2="234" y2="184" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#fff0fa" />
      <stop offset="100%" stop-color="#ffe4d6" />
    </linearGradient>
    <linearGradient id="sucPopperCone" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff4da6" />
      <stop offset="100%" stop-color="#c9126d" />
    </linearGradient>
    <linearGradient id="sucGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff5bd" />
      <stop offset="45%" stop-color="#ffc33b" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
    <linearGradient id="sucCheckGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#22c55e" />
      <stop offset="100%" stop-color="#059669" />
    </linearGradient>
    <linearGradient id="sucShirtGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#10b981" />
      <stop offset="100%" stop-color="#059669" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="124" ry="58" fill="url(#sucAura)" />
  <path d="M116 112 C124 82, 152 62, 182 68" stroke="#ffc23d" stroke-width="2.6" stroke-linecap="round" stroke-dasharray="5 5" fill="none" />
  <path d="M124 102 C142 74, 174 56, 206 60" stroke="#ff4da6" stroke-width="2.2" stroke-linecap="round" fill="none" opacity="0.85" />
  <path d="M238 66 C256 54, 276 62, 286 78" stroke="#22c55e" stroke-width="2.4" stroke-linecap="round" fill="none" opacity="0.85" />
  <polygon points="148,54 156,57 153,64 145,61" fill="#ff2696" />
  <polygon points="212,48 221,44 224,52 215,56" fill="#22c55e" />
  <polygon points="262,56 270,58 267,66 259,64" fill="#ffc23d" />
  <circle cx="178" cy="54" r="3" fill="#ff7a29" />
  <circle cx="314" cy="108" r="3" fill="#22c55e" />
  <g transform="translate(88, 178)">
    <path d="M-8 14 L8 -26 L34 0 Z" fill="url(#sucPopperCone)" stroke="#ffe082" stroke-width="1.3" stroke-linejoin="round" />
    <path d="M2 -10 L18 6 M-2 2 L10 10" stroke="url(#sucGold)" stroke-width="3.2" stroke-linecap="round" />
    <path d="M16 -24 C20 -34, 28 -36, 32 -30" stroke="#ffc23d" stroke-width="2.6" stroke-linecap="round" fill="none" />
    <path d="M26 -16 C36 -22, 42 -16, 40 -8" stroke="#22c55e" stroke-width="2.6" stroke-linecap="round" fill="none" />
    <circle cx="24" cy="-36" r="2.8" fill="#ff2e93" />
    <circle cx="42" cy="-22" r="2.5" fill="#ffc23d" />
  </g>
  <ellipse cx="188" cy="204" rx="58" ry="8" fill="#059669" opacity="0.14" />
  <rect x="130" y="112" width="114" height="84" rx="16" fill="url(#sucVideoFrame)" stroke="#ffffff" stroke-width="2" />
  <rect x="142" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="158" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="174" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="190" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="206" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="222" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="142" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="158" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="174" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="190" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="206" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="222" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="140" y="128" width="94" height="52" rx="9" fill="url(#sucScreenBg)" />
  <circle cx="187" cy="154" r="16" fill="url(#sucVideoFrame)" opacity="0.92" />
  <polygon points="183,146.5 196,154 183,161.5" fill="#ffffff" />
  <rect x="145" y="133" width="22" height="12" rx="4" fill="#16a34a" />
  <text x="156" y="142" text-anchor="middle" fill="#ffffff" font-family="sans-serif" font-size="7.5" font-weight="800">HD</text>
  <circle cx="240" cy="116" r="18" fill="#ffffff" />
  <circle cx="240" cy="116" r="14.5" fill="url(#sucCheckGrad)" />
  <path d="M233.5 116.5 L238 121 L247 111" stroke="#ffffff" stroke-width="2.9" stroke-linecap="round" stroke-linejoin="round" fill="none" />
  <ellipse cx="286" cy="198" rx="18" ry="4.2" fill="#059669" opacity="0.16" />
  <g transform="translate(286, 162)">
    <path d="M-4 16 L-10 30" stroke="#475569" stroke-width="4" stroke-linecap="round" />
    <path d="M4 16 L10 30" stroke="#475569" stroke-width="4" stroke-linecap="round" />
    <ellipse cx="-11.5" cy="31" rx="4.2" ry="2.2" fill="#10b981" />
    <ellipse cx="11.5" cy="31" rx="4.2" ry="2.2" fill="#10b981" />
    <rect x="-10" y="0" width="20" height="19" rx="8.5" fill="url(#sucShirtGrad)" />
    <path d="M-8 6 Q-18 -2 -16 -14" stroke="#ffe0c8" stroke-width="3.8" stroke-linecap="round" fill="none" />
    <path d="M8 6 Q18 -2 16 -14" stroke="#ffe0c8" stroke-width="3.8" stroke-linecap="round" fill="none" />
    <circle cx="-16" cy="-15" r="2.8" fill="#ffe0c8" />
    <circle cx="16" cy="-15" r="2.8" fill="#ffe0c8" />
    <circle cx="0" cy="-11" r="11" fill="#ffe0c8" stroke="#f0b692" stroke-width="1" />
    <path d="M-5.5 -12 Q-3.5 -14.5 -1.5 -12" stroke="#2c1d26" stroke-width="1.5" stroke-linecap="round" fill="none" />
    <path d="M1.5 -12 Q3.5 -14.5 5.5 -12" stroke="#2c1d26" stroke-width="1.5" stroke-linecap="round" fill="none" />
    <path d="M-3.5 -7 Q0 -3.5 3.5 -7" stroke="#c2415c" stroke-width="1.6" stroke-linecap="round" fill="none" />
    <circle cx="-6.5" cy="-9" r="1.8" fill="#ff96b8" opacity="0.65" />
    <circle cx="6.5" cy="-9" r="1.8" fill="#ff96b8" opacity="0.65" />
    <path d="M0 -34 L9 -19 L-9 -19 Z" fill="#ff3c96" stroke="#ffe599" stroke-width="1" stroke-linejoin="round" />
    <path d="M-4.5 -25.5 L4.5 -23.5" stroke="#ffd24c" stroke-width="1.8" />
    <circle cx="0" cy="-35.5" r="3.2" fill="url(#sucGold)" />
  </g>
  <path d="M128 66 C129.5 73, 131 75, 138 76.5 C131 78, 129.5 80, 128 87 C126.5 80, 125 78, 118 76.5 C125 75, 126.5 73, 128 66 Z" fill="#ffcf33" />
  <path d="M294 64 C295.2 70, 297 71.8, 303 73 C297 74.2, 295.2 76, 294 82 C292.8 76, 291 74.2, 285 73 C291 71.8, 292.8 70, 294 64 Z" fill="#22c55e" />
</svg>
''';

const String _deleteStaticSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="delAura" cx="50%" cy="62%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.95" />
      <stop offset="68%" stop-color="#ffd6e8" stop-opacity="0.38" />
      <stop offset="100%" stop-color="#ffd6e8" stop-opacity="0" />
    </radialGradient>
    <linearGradient id="delCakeBot" x1="100" y1="154" x2="206" y2="210" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff8bc5" />
      <stop offset="55%" stop-color="#f23592" />
      <stop offset="100%" stop-color="#ba1464" />
    </linearGradient>
    <linearGradient id="delCakeTop" x1="118" y1="122" x2="188" y2="158" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ffb3db" />
      <stop offset="100%" stop-color="#f2499d" />
    </linearGradient>
    <linearGradient id="delBinBody" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff5b8d" />
      <stop offset="55%" stop-color="#e81b63" />
      <stop offset="100%" stop-color="#a80a43" />
    </linearGradient>
    <linearGradient id="delHatGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff66b5" />
      <stop offset="100%" stop-color="#ff8533" />
    </linearGradient>
    <linearGradient id="delGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="122" ry="58" fill="url(#delAura)" />
  <path d="M68 88 Q200 112 332 88" stroke="#f092c2" stroke-width="1.8" stroke-linecap="round" fill="none" />
  <polygon points="88,92 106,95 95,112" fill="#ff4d94" />
  <polygon points="118,97 136,99 126,116" fill="#ffc23d" />
  <polygon points="150,100 168,101 159,118" fill="#ff7a59" />
  <polygon points="232,101 250,100 241,118" fill="#c060f5" />
  <polygon points="264,99 282,97 274,116" fill="#ffc23d" />
  <polygon points="294,95 312,92 305,112" fill="#ff4d94" />
  <g transform="translate(88, 178) rotate(-18) scale(0.56)">
    <path d="M0 -32 L26 28 C12 35, -12 35, -26 28 Z" fill="url(#delHatGrad)" stroke="#ffe28a" stroke-width="1.4" stroke-linejoin="round" />
    <path d="M-11 -4 L14 8 L17 16 L-14 4 Z" fill="url(#delGold)" opacity="0.9" />
    <circle cx="-18" cy="29" r="5" fill="url(#delGold)" />
    <circle cx="0" cy="33" r="5.5" fill="url(#delGold)" />
    <circle cx="18" cy="29" r="5" fill="url(#delGold)" />
    <circle cx="0" cy="-34" r="8" fill="url(#delGold)" />
  </g>
  <ellipse cx="154" cy="206" rx="64" ry="12.5" fill="#fff0c9" stroke="#e5a93c" stroke-width="1.5" />
  <path d="M104 162 L104 198 C104 209, 204 209, 204 198 L204 162 Z" fill="url(#delCakeBot)" />
  <ellipse cx="154" cy="162" rx="50" ry="12.5" fill="#fff9fd" />
  <path d="M104 162 C104 174, 113 177, 119 169 C125 180, 136 180, 142 170 C148 181, 160 181, 166 170 C172 180, 183 180, 189 169 C195 177, 204 174, 204 162 C188 171, 120 171, 104 162 Z" fill="#ffffff" />
  <path d="M120 128 L120 158 C120 166, 188 166, 188 158 L188 128 Z" fill="url(#delCakeTop)" />
  <ellipse cx="154" cy="128" rx="34" ry="9" fill="#ffffff" />
  <path d="M120 128 C120 138, 127 140, 133 134 C139 142, 147 142, 154 135 C161 142, 169 142, 175 134 C181 140, 188 138, 188 128 C177 135, 131 135, 120 128 Z" fill="#ffffff" />
  <circle cx="134" cy="127" r="3.2" fill="#ff2a7a" />
  <circle cx="174" cy="127" r="3.2" fill="#ff2a7a" />
  <rect x="139" y="104" width="5" height="23" rx="2.3" fill="#ffffff" stroke="#ff66b2" stroke-width="0.9" />
  <path d="M141.5 91 C145 96, 145 102, 141.5 104 C138 102, 138 96, 141.5 91 Z" fill="#ffb703" />
  <rect x="151.5" y="98" width="5.2" height="29" rx="2.3" fill="#ffffff" stroke="#ff66b2" stroke-width="0.9" />
  <path d="M154.1 85 C157.8 90, 157.8 96, 154.1 98 C150.4 96, 150.4 90, 154.1 85 Z" fill="#ffb703" />
  <rect x="164" y="104" width="5" height="23" rx="2.3" fill="#ffffff" stroke="#ff66b2" stroke-width="0.9" />
  <path d="M166.5 91 C170 96, 170 102, 166.5 104 C163 102, 163 96, 166.5 91 Z" fill="#ffb703" />
  <path d="M198 134 Q236 86 274 128" stroke="#ff4d94" stroke-width="2.4" stroke-dasharray="5 5" stroke-linecap="round" fill="none" opacity="0.78" />
  <ellipse cx="276" cy="204" rx="28" ry="5.5" fill="#b31b5e" opacity="0.2" />
  <g transform="translate(276, 166)">
    <path d="M-21 -15 L21 -15 L17 31 C16.6 35, 13 38, 8.5 38 L-8.5 38 C-13 38, -16.6 35, -17 31 Z" fill="url(#delBinBody)" stroke="#ffb3cf" stroke-width="1.3" />
    <line x1="-8" y1="-5" x2="-6.5" y2="27" stroke="#ffffff" stroke-width="2.8" stroke-linecap="round" opacity="0.92" />
    <line x1="0" y1="-5" x2="0" y2="27" stroke="#ffffff" stroke-width="2.8" stroke-linecap="round" opacity="0.92" />
    <line x1="8" y1="-5" x2="6.5" y2="27" stroke="#ffffff" stroke-width="2.8" stroke-linecap="round" opacity="0.92" />
  </g>
  <path d="M196 54 C197.5 61, 199 63, 206 64.5 C199 66, 197.5 68, 196 75 C194.5 68, 193 66, 186 64.5 C193 63, 194.5 61, 196 54 Z" fill="#ffcf33" />
  <circle cx="316" cy="126" r="3" fill="#ffcf33" />
  <circle cx="80" cy="130" r="2.8" fill="#ff5ca8" />
</svg>
''';

const String _deleteSliceSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <g transform="translate(274, 132)">
    <path d="M-16 4 L16 -5 L16 12 L-16 18 Z" fill="#ff73b8" stroke="#ffffff" stroke-width="1.4" stroke-linejoin="round" />
    <path d="M-16 9 L16 1" stroke="#fff4fa" stroke-width="3" />
    <path d="M-16 13.5 L16 6.5" stroke="#ff3c96" stroke-width="2" />
    <path d="M-16 4 L1 -10 L16 -5 Z" fill="#ffffff" stroke="#ffd1e8" stroke-width="1" stroke-linejoin="round" />
    <circle cx="3" cy="-8.5" r="4.2" fill="#ff175c" />
    <circle cx="1.8" cy="-9.8" r="1.2" fill="#ffffff" opacity="0.8" />
    <path d="M4 -12 Q7 -16 10 -15" stroke="#16a34a" stroke-width="1.5" stroke-linecap="round" fill="none" />
  </g>
</svg>
''';

const String _deleteLidSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="delBinLid" x1="0%" y1="0%" x2="100%" y2="0%">
      <stop offset="0%" stop-color="#ff94b8" />
      <stop offset="100%" stop-color="#ef266b" />
    </linearGradient>
  </defs>
  <g transform="translate(276, 144)">
    <rect x="-24" y="-4.5" width="48" height="9" rx="4.5" fill="url(#delBinLid)" stroke="#ffe2ee" stroke-width="1.3" />
    <path d="M-8.5 -4.5 C-8.5 -11.5, 8.5 -11.5, 8.5 -4.5" stroke="#ef266b" stroke-width="3.4" stroke-linecap="round" fill="none" />
  </g>
</svg>
''';

const String _confirmStaticSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="cnfAura" cx="50%" cy="62%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.95" />
      <stop offset="68%" stop-color="#ffe2d4" stop-opacity="0.38" />
      <stop offset="100%" stop-color="#ffe2d4" stop-opacity="0" />
    </radialGradient>
    <linearGradient id="cnfBoardBody" x1="184" y1="126" x2="296" y2="206" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff6cb5" />
      <stop offset="55%" stop-color="#e82688" />
      <stop offset="100%" stop-color="#b01062" />
    </linearGradient>
    <linearGradient id="cnfBoardScreen" x1="196" y1="138" x2="284" y2="196" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#fff8fc" />
      <stop offset="100%" stop-color="#ffe0f2" />
    </linearGradient>
    <linearGradient id="cnfBadgeGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff12a4" />
      <stop offset="55%" stop-color="#ff4e62" />
      <stop offset="100%" stop-color="#ff8a00" />
    </linearGradient>
    <linearGradient id="cnfHatGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff66b5" />
      <stop offset="100%" stop-color="#ff882e" />
    </linearGradient>
    <linearGradient id="cnfGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="122" ry="58" fill="url(#cnfAura)" />
  <path d="M96 86 C104 74, 118 78, 114 89 C110 96, 120 100, 126 92" stroke="#ffb830" stroke-width="2.6" stroke-linecap="round" fill="none" />
  <path d="M298 76 C306 66, 318 70, 314 80 C310 87, 320 91, 326 83" stroke="#ff5ea8" stroke-width="2.4" stroke-linecap="round" fill="none" />
  <path d="M286 96 V80 L296 77 V93" stroke="#ff529c" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" fill="none" />
  <circle cx="283.5" cy="96" r="2.8" fill="#ff529c" />
  <circle cx="293.5" cy="93" r="2.8" fill="#ff529c" />
  <ellipse cx="242" cy="204" rx="58" ry="8" fill="#b31b5e" opacity="0.16" />
  <g transform="translate(274, 152) rotate(12)">
    <rect x="-22" y="-26" width="44" height="52" rx="6" fill="#ffffff" stroke="#ffd2ea" stroke-width="1.4" />
    <rect x="-17" y="-20" width="34" height="32" rx="3" fill="#ffe6f5" />
    <path d="M0 -11 L2.5 -5 L9 -4.2 L4.2 0 L5.4 6.5 L0 3.2 L-5.4 6.5 L-4.2 0 L-9 -4.2 L-2.5 -5 Z" fill="#ffb830" />
  </g>
  <rect x="184" y="130" width="106" height="72" rx="14" fill="url(#cnfBoardBody)" stroke="#ffd6ec" stroke-width="1.5" />
  <g transform="translate(186, 130) rotate(-14)">
    <rect x="0" y="-16" width="102" height="16" rx="5" fill="#ff2e8d" stroke="#ffe2f0" stroke-width="1.2" />
    <polygon points="14,-16 26,-16 18,0 6,0" fill="#ffffff" />
    <polygon points="40,-16 52,-16 44,0 32,0" fill="#ffffff" />
    <polygon points="66,-16 78,-16 70,0 58,0" fill="#ffffff" />
    <polygon points="90,-16 99,-16 92,0 82,0" fill="#ffffff" />
  </g>
  <rect x="194" y="140" width="86" height="52" rx="8" fill="url(#cnfBoardScreen)" />
  <path d="M228 164 L230 174 H244 L246 164 Z" fill="#ff73b8" />
  <path d="M226 164 C226 157, 232 153, 237 153 C242 153, 248 157, 248 164 Z" fill="#ffffff" stroke="#ff99cc" stroke-width="1" />
  <circle cx="237" cy="151.5" r="2.6" fill="#ff2674" />
  <rect x="204" y="180" width="66" height="4.5" rx="2.2" fill="#f7c6e0" />
  <rect x="204" y="180" width="38" height="4.5" rx="2.2" fill="url(#cnfBadgeGrad)" />
  <circle cx="242" cy="182.2" r="4" fill="#ffffff" stroke="#ff2e8d" stroke-width="2" />
  <g transform="translate(274, 102) rotate(18) scale(0.58)">
    <path d="M0 -30 L26 28 C12 35, -12 35, -26 28 Z" fill="url(#cnfHatGrad)" stroke="#ffe28a" stroke-width="1.4" stroke-linejoin="round" />
    <path d="M-10 -5 L13 7 L16 15 L-13 3 Z" fill="url(#cnfGold)" opacity="0.92" />
    <circle cx="-18" cy="29" r="5" fill="url(#cnfGold)" />
    <circle cx="0" cy="33" r="5.5" fill="url(#cnfGold)" />
    <circle cx="18" cy="29" r="5" fill="url(#cnfGold)" />
    <circle cx="0" cy="-32" r="8" fill="url(#cnfGold)" />
  </g>
  <ellipse cx="132" cy="198" rx="18" ry="4.2" fill="#a82068" opacity="0.18" />
  <circle cx="151" cy="122" r="2.6" fill="#ffffff" stroke="#ff5aa0" stroke-width="1.2" />
  <circle cx="159" cy="112" r="3.8" fill="#ffffff" stroke="#ff5aa0" stroke-width="1.2" />
  <circle cx="172" cy="95" r="15" fill="url(#cnfBadgeGrad)" stroke="#ffffff" stroke-width="2" />
  <path d="M168.5 91.5 C168.5 89, 170.2 87.5, 172.4 87.5 C174.6 87.5, 176.2 88.8, 176.2 90.9 C176.2 92.6, 175.2 93.5, 173.6 94.4 C172.4 95.1, 172.1 95.8, 172.1 97.2" stroke="#ffffff" stroke-width="2.4" stroke-linecap="round" fill="none" />
  <circle cx="172.1" cy="101.2" r="1.6" fill="#ffffff" />
  <path d="M224 58 C225.2 65, 227 67, 234 68 C227 69, 225.2 71, 224 78 C222.8 71, 221 69, 214 68 C221 67, 222.8 65, 224 58 Z" fill="#ffcf33" />
  <circle cx="92" cy="138" r="2.8" fill="#ffcf33" />
  <circle cx="320" cy="154" r="2.8" fill="#ff52ab" />
</svg>
''';

const String _confirmGuySvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="cnfBadgeGrad2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff12a4" />
      <stop offset="55%" stop-color="#ff4e62" />
      <stop offset="100%" stop-color="#ff8a00" />
    </linearGradient>
    <linearGradient id="cnfHatGrad2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff66b5" />
      <stop offset="100%" stop-color="#ff882e" />
    </linearGradient>
    <linearGradient id="cnfGold2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <g transform="translate(132, 161)">
    <path d="M-4 17 L-5 33" stroke="#6d3564" stroke-width="4" stroke-linecap="round" />
    <path d="M4 17 L5 33" stroke="#6d3564" stroke-width="4" stroke-linecap="round" />
    <ellipse cx="-6.5" cy="34" rx="4.2" ry="2.2" fill="#ff3c8e" />
    <ellipse cx="6.5" cy="34" rx="4.2" ry="2.2" fill="#ff3c8e" />
    <rect x="-10" y="0" width="20" height="20" rx="8.5" fill="url(#cnfBadgeGrad2)" />
    <path d="M-9 7 Q-15 13 -9 17" stroke="#ffe0c8" stroke-width="3.6" stroke-linecap="round" fill="none" />
    <circle cx="0" cy="-11" r="11.5" fill="#ffe0c8" stroke="#f0b692" stroke-width="1" />
    <circle cx="-3" cy="-12.5" r="1.5" fill="#2c1d26" />
    <circle cx="4.2" cy="-12.5" r="1.5" fill="#2c1d26" />
    <path d="M-1.5 -6.5 Q1 -8 3.5 -6.5" stroke="#9e5a48" stroke-width="1.4" stroke-linecap="round" fill="none" />
    <circle cx="-6.5" cy="-9.5" r="1.8" fill="#ff96b8" opacity="0.6" />
    <circle cx="7" cy="-9.5" r="1.8" fill="#ff96b8" opacity="0.6" />
    <path d="M-1 -35 L8.5 -19 L-10.5 -19 Z" fill="url(#cnfHatGrad2)" stroke="#ffe599" stroke-width="1" stroke-linejoin="round" />
    <path d="M-5 -26 L5 -24" stroke="#ffd24c" stroke-width="1.7" />
    <circle cx="-1" cy="-36.5" r="3.2" fill="url(#cnfGold2)" />
    <path d="M9 8 Q14 0 6.5 -4" stroke="#ffe0c8" stroke-width="3.6" stroke-linecap="round" fill="none" />
    <circle cx="6" cy="-4.5" r="2.8" fill="#ffe0c8" />
  </g>
</svg>
''';

const String _logoutStaticSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="logAura" cx="50%" cy="62%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.95" />
      <stop offset="68%" stop-color="#efd6ff" stop-opacity="0.38" />
      <stop offset="100%" stop-color="#efd6ff" stop-opacity="0" />
    </radialGradient>
    <radialGradient id="logBalOrchid" cx="35%" cy="28%" r="68%">
      <stop offset="0%" stop-color="#f8ebff" />
      <stop offset="30%" stop-color="#cf78f0" />
      <stop offset="72%" stop-color="#963bc2" />
      <stop offset="100%" stop-color="#6d2294" />
    </radialGradient>
    <linearGradient id="logGiftPurple" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#c972ff" />
      <stop offset="100%" stop-color="#8428c7" />
    </linearGradient>
    <linearGradient id="logGiftPink" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff7ac4" />
      <stop offset="100%" stop-color="#d92184" />
    </linearGradient>
    <linearGradient id="logDoorFrame" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#b95ef2" />
      <stop offset="55%" stop-color="#e3369b" />
      <stop offset="100%" stop-color="#ff6e40" />
    </linearGradient>
    <linearGradient id="logDoorGlow" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff8d6" />
      <stop offset="100%" stop-color="#ffd5f0" />
    </linearGradient>
    <linearGradient id="logGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="122" ry="58" fill="url(#logAura)" />
  <path d="M104 114 C102 134, 114 146, 124 162" stroke="#a35cc9" stroke-width="1.4" stroke-linecap="round" opacity="0.82" />
  <ellipse cx="102" cy="88" rx="19" ry="25" transform="rotate(-12 102 88)" fill="url(#logBalOrchid)" />
  <path d="M104.5 111 L108.5 116 Q105 117.5 101.5 116 Z" fill="#6d2294" />
  <ellipse cx="144" cy="202" rx="54" ry="8" fill="#8222a8" opacity="0.16" />
  <rect x="98" y="158" width="68" height="42" rx="8" fill="url(#logGiftPurple)" stroke="#ebd1ff" stroke-width="1.2" />
  <rect x="94" y="150" width="76" height="12" rx="5" fill="#d994ff" stroke="#f5e3ff" stroke-width="1.2" />
  <rect x="126" y="150" width="12" height="50" fill="url(#logGold)" />
  <rect x="98" y="175" width="68" height="9" fill="url(#logGold)" opacity="0.92" />
  <g transform="translate(148, 134) rotate(8)">
    <rect x="-24" y="-12" width="48" height="32" rx="6" fill="url(#logGiftPink)" stroke="#ffd6ec" stroke-width="1.2" />
    <rect x="-27" y="-18" width="54" height="10" rx="4" fill="#ff9bd4" stroke="#ffe8f5" stroke-width="1.1" />
    <rect x="-5" y="-18" width="10" height="38" fill="#ffffff" opacity="0.92" />
    <path d="M0 -18 C-14 -32, -22 -18, -4 -18 Z" fill="#ffd24c" />
    <path d="M0 -18 C14 -32, 22 -18, 4 -18 Z" fill="#ffd24c" />
    <circle cx="0" cy="-18" r="3.5" fill="#fff2b2" />
  </g>
  <g transform="translate(178, 194) rotate(-14)">
    <polygon points="-14,-4 12,-9 12,5 -14,2" fill="#ffc23d" stroke="#fff2b2" stroke-width="1" stroke-linejoin="round" />
    <path d="M-6,-5 L-2,3 M2,-7 L6,4" stroke="#ff3c96" stroke-width="2" />
    <circle cx="-15" cy="-1" r="3" fill="#ff3c96" />
  </g>
  <ellipse cx="266" cy="196" rx="48" ry="4.8" fill="#8222a8" opacity="0.16" />
  <g transform="translate(270, 128)">
    <path d="M3 66 L3 15 C3 6.8, 9.8 0, 18 0 L28 0 C36.2 0, 43 6.8, 43 15 L43 66 Z" fill="url(#logDoorGlow)" stroke="url(#logDoorFrame)" stroke-width="2.4" />
    <path d="M22 2 L41 8 L41 62 L22 66 Z" fill="url(#logDoorFrame)" opacity="0.92" />
    <circle cx="27" cy="35" r="2.2" fill="#fff3b8" />
    <path d="M8.5 33 H17.5 M14 29.5 L18 33 L14 36.5" stroke="#d92b8e" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" fill="none" />
  </g>
  <path d="M168 62 C169.5 69, 171 71, 178 72.5 C171 74, 169.5 76, 168 83 C166.5 76, 165 74, 158 72.5 C165 71, 166.5 69, 168 62 Z" fill="#ffcf33" />
  <path d="M254 74 C255 80, 256.5 81.5, 262.5 82.5 C256.5 83.5, 255 85, 254 91 C253 85, 251.5 83.5, 245.5 82.5 C251.5 81.5, 253 80, 254 74 Z" fill="#c052e8" />
  <circle cx="322" cy="112" r="2.8" fill="#ffcf33" />
</svg>
''';

const String _logoutGuySvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="logDoorFrame2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#b95ef2" />
      <stop offset="55%" stop-color="#e3369b" />
      <stop offset="100%" stop-color="#ff6e40" />
    </linearGradient>
    <linearGradient id="logGold2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff4ba" />
      <stop offset="50%" stop-color="#ffc23d" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <g transform="translate(232, 161)">
    <path d="M-3 17 L-8 31" stroke="#5b3473" stroke-width="3.8" stroke-linecap="round" />
    <path d="M3.5 17 L10 30" stroke="#5b3473" stroke-width="3.8" stroke-linecap="round" />
    <ellipse cx="-9" cy="31.5" rx="4" ry="2" fill="#e62995" />
    <ellipse cx="11.5" cy="30.5" rx="4" ry="2" fill="#e62995" />
    <rect x="-8" y="1" width="16" height="18" rx="7" fill="url(#logDoorFrame2)" />
    <circle cx="0" cy="-8.5" r="10" fill="#ffe0c8" stroke="#eeb490" stroke-width="1" />
    <circle cx="4.2" cy="-9.5" r="1.4" fill="#2c1d26" />
    <path d="M2.8 -5.2 Q5.5 -4 7 -5.8" stroke="#9e5a48" stroke-width="1.3" stroke-linecap="round" fill="none" />
    <circle cx="1.2" cy="-6.8" r="1.6" fill="#ff96b8" opacity="0.6" />
    <path d="M-1 -29.5 L7.5 -16 L-8.5 -16 Z" fill="#ff3c96" stroke="#ffe599" stroke-width="1" stroke-linejoin="round" />
    <path d="M-4 -22 L4 -20" stroke="#ffd24c" stroke-width="1.7" />
    <circle cx="-1" cy="-31" r="2.8" fill="url(#logGold2)" />
    <path d="M5.5 7 L17 9" stroke="#ffe0c8" stroke-width="3.6" stroke-linecap="round" />
    <g transform="translate(23.5, 6)">
      <ellipse cx="0" cy="5.5" rx="10" ry="2.5" fill="#ffe8a8" stroke="#d99a26" stroke-width="0.8" />
      <rect x="-7.5" y="-3" width="15" height="8.5" rx="2.2" fill="#ff66b2" />
      <path d="M-7.5 -1 Q-3.8 1.8 0 -1 Q3.8 1.8 7.5 -1 L7.5 -3 L-7.5 -3 Z" fill="#ffffff" />
      <rect x="-1.1" y="-8.5" width="2.2" height="5.5" rx="1" fill="#ffffff" stroke="#ff3399" stroke-width="0.5" />
      <path d="M0 -13 C1.9 -10.8, 1.9 -9, 0 -8.5 C-1.9 -9, -1.9 -10.8, 0 -13 Z" fill="#ffb703" />
    </g>
  </g>
</svg>
''';

const String _successStaticSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="sucAura" cx="50%" cy="60%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.96" />
      <stop offset="65%" stop-color="#d8fae6" stop-opacity="0.4" />
      <stop offset="100%" stop-color="#ffd9f4" stop-opacity="0" />
    </radialGradient>
    <linearGradient id="sucVideoFrame" x1="126" y1="106" x2="246" y2="196" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff2696" />
      <stop offset="52%" stop-color="#ff5e6c" />
      <stop offset="100%" stop-color="#ff9924" />
    </linearGradient>
    <linearGradient id="sucScreenBg" x1="138" y1="118" x2="234" y2="184" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#fff0fa" />
      <stop offset="100%" stop-color="#ffe4d6" />
    </linearGradient>
    <linearGradient id="sucCheckGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#22c55e" />
      <stop offset="100%" stop-color="#059669" />
    </linearGradient>
  </defs>
  <ellipse cx="200" cy="154" rx="124" ry="58" fill="url(#sucAura)" />
  <path d="M116 112 C124 82, 152 62, 182 68" stroke="#ffc23d" stroke-width="2.6" stroke-linecap="round" stroke-dasharray="5 5" fill="none" />
  <path d="M124 102 C142 74, 174 56, 206 60" stroke="#ff4da6" stroke-width="2.2" stroke-linecap="round" fill="none" opacity="0.85" />
  <path d="M238 66 C256 54, 276 62, 286 78" stroke="#22c55e" stroke-width="2.4" stroke-linecap="round" fill="none" opacity="0.85" />
  <polygon points="148,54 156,57 153,64 145,61" fill="#ff2696" />
  <polygon points="212,48 221,44 224,52 215,56" fill="#22c55e" />
  <polygon points="262,56 270,58 267,66 259,64" fill="#ffc23d" />
  <circle cx="178" cy="54" r="3" fill="#ff7a29" />
  <circle cx="314" cy="108" r="3" fill="#22c55e" />
  <ellipse cx="188" cy="204" rx="58" ry="8" fill="#059669" opacity="0.14" />
  <rect x="130" y="112" width="114" height="84" rx="16" fill="url(#sucVideoFrame)" stroke="#ffffff" stroke-width="2" />
  <rect x="142" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="158" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="174" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="190" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="206" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="222" y="118" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="142" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="158" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="174" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="190" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="206" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="222" y="185" width="9" height="5" rx="2" fill="#ffffff" opacity="0.7" />
  <rect x="140" y="128" width="94" height="52" rx="9" fill="url(#sucScreenBg)" />
  <circle cx="187" cy="154" r="16" fill="url(#sucVideoFrame)" opacity="0.92" />
  <polygon points="183,146.5 196,154 183,161.5" fill="#ffffff" />
  <rect x="145" y="133" width="22" height="12" rx="4" fill="#16a34a" />
  <text x="156" y="142" text-anchor="middle" fill="#ffffff" font-family="sans-serif" font-size="7.5" font-weight="800">HD</text>
  <circle cx="240" cy="116" r="18" fill="#ffffff" />
  <circle cx="240" cy="116" r="14.5" fill="url(#sucCheckGrad)" />
  <path d="M233.5 116.5 L238 121 L247 111" stroke="#ffffff" stroke-width="2.9" stroke-linecap="round" stroke-linejoin="round" fill="none" />
  <ellipse cx="286" cy="198" rx="18" ry="4.2" fill="#059669" opacity="0.16" />
  <path d="M128 66 C129.5 73, 131 75, 138 76.5 C131 78, 129.5 80, 128 87 C126.5 80, 125 78, 118 76.5 C125 75, 126.5 73, 128 66 Z" fill="#ffcf33" />
  <path d="M294 64 C295.2 70, 297 71.8, 303 73 C297 74.2, 295.2 76, 294 82 C292.8 76, 291 74.2, 285 73 C291 71.8, 292.8 70, 294 64 Z" fill="#22c55e" />
</svg>
''';

const String _successPopperSvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="sucPopperCone2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff4da6" />
      <stop offset="100%" stop-color="#c9126d" />
    </linearGradient>
    <linearGradient id="sucGold2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff5bd" />
      <stop offset="45%" stop-color="#ffc33b" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <g transform="translate(88, 178)">
    <path d="M-8 14 L8 -26 L34 0 Z" fill="url(#sucPopperCone2)" stroke="#ffe082" stroke-width="1.3" stroke-linejoin="round" />
    <path d="M2 -10 L18 6 M-2 2 L10 10" stroke="url(#sucGold2)" stroke-width="3.2" stroke-linecap="round" />
    <path d="M16 -24 C20 -34, 28 -36, 32 -30" stroke="#ffc23d" stroke-width="2.6" stroke-linecap="round" fill="none" />
    <path d="M26 -16 C36 -22, 42 -16, 40 -8" stroke="#22c55e" stroke-width="2.6" stroke-linecap="round" fill="none" />
    <circle cx="24" cy="-36" r="2.8" fill="#ff2e93" />
    <circle cx="42" cy="-22" r="2.5" fill="#ffc23d" />
  </g>
</svg>
''';

const String _successGuySvg = '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <linearGradient id="sucShirtGrad2" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#10b981" />
      <stop offset="100%" stop-color="#059669" />
    </linearGradient>
    <linearGradient id="sucGold3" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff5bd" />
      <stop offset="45%" stop-color="#ffc33b" />
      <stop offset="100%" stop-color="#d47d08" />
    </linearGradient>
  </defs>
  <g transform="translate(286, 162)">
    <path d="M-4 16 L-10 30" stroke="#475569" stroke-width="4" stroke-linecap="round" />
    <path d="M4 16 L10 30" stroke="#475569" stroke-width="4" stroke-linecap="round" />
    <ellipse cx="-11.5" cy="31" rx="4.2" ry="2.2" fill="#10b981" />
    <ellipse cx="11.5" cy="31" rx="4.2" ry="2.2" fill="#10b981" />
    <rect x="-10" y="0" width="20" height="19" rx="8.5" fill="url(#sucShirtGrad2)" />
    <path d="M-8 6 Q-18 -2 -16 -14" stroke="#ffe0c8" stroke-width="3.8" stroke-linecap="round" fill="none" />
    <path d="M8 6 Q18 -2 16 -14" stroke="#ffe0c8" stroke-width="3.8" stroke-linecap="round" fill="none" />
    <circle cx="-16" cy="-15" r="2.8" fill="#ffe0c8" />
    <circle cx="16" cy="-15" r="2.8" fill="#ffe0c8" />
    <circle cx="0" cy="-11" r="11" fill="#ffe0c8" stroke="#f0b692" stroke-width="1" />
    <path d="M-5.5 -12 Q-3.5 -14.5 -1.5 -12" stroke="#2c1d26" stroke-width="1.5" stroke-linecap="round" fill="none" />
    <path d="M1.5 -12 Q3.5 -14.5 5.5 -12" stroke="#2c1d26" stroke-width="1.5" stroke-linecap="round" fill="none" />
    <path d="M-3.5 -7 Q0 -3.5 3.5 -7" stroke="#c2415c" stroke-width="1.6" stroke-linecap="round" fill="none" />
    <circle cx="-6.5" cy="-9" r="1.8" fill="#ff96b8" opacity="0.65" />
    <circle cx="6.5" cy="-9" r="1.8" fill="#ff96b8" opacity="0.65" />
    <path d="M0 -34 L9 -19 L-9 -19 Z" fill="#ff3c96" stroke="#ffe599" stroke-width="1" stroke-linejoin="round" />
    <path d="M-4.5 -25.5 L4.5 -23.5" stroke="#ffd24c" stroke-width="1.8" />
    <circle cx="0" cy="-35.5" r="3.2" fill="url(#sucGold3)" />
  </g>
</svg>
''';
