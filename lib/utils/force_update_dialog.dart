import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import '../data/models/app_update_model.dart';
import '../services/log_event_manager.dart';
import '../services/remote_config_service.dart';
import '../theme/app_colors.dart';

/// Birthday-theme update dialog — visual match of the HTML envelope + rocket SVG.
/// - Force (`force_update_required: true`): no Later, non-dismissible.
/// - Soft: Later button, app continues.
class ForceUpdateDialog extends StatefulWidget {
  const ForceUpdateDialog({super.key, required this.info});

  final AppUpdateInfo info;

  static bool _isShowing = false;
  static bool _softPromptedThisSession = false;

  /// Shared gate for splash, shortcuts, and deep entry points.
  /// Returns `false` when a force-update blocks further navigation.
  static Future<bool> checkAndPrompt({bool forceOnly = false}) async {
    final info = await RemoteConfigService.checkAppUpdate();
    if (!info.hasUpdate) return true;
    if (forceOnly && !info.isForceUpdate) return true;
    // Soft once per cold start; force always prompts.
    if (info.isSoftUpdate && _softPromptedThisSession) return true;
    if (kDebugMode) {
      debugPrint(
        '📣 [ForceUpdateDialog] checkAndPrompt '
        'type=${info.updateType.name} forceOnly=$forceOnly '
        'overlay=${Get.overlayContext != null}',
      );
    }
    await show(info: info);
    if (info.isSoftUpdate) _softPromptedThisSession = true;
    return !info.isForceUpdate;
  }

  static Future<void> _waitForOverlay({
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final started = DateTime.now();
    while (Get.overlayContext == null) {
      if (DateTime.now().difference(started) >= timeout) break;
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  static Future<void> show({required AppUpdateInfo info}) async {
    if (_isShowing) {
      if (kDebugMode) {
        debugPrint('⚠️ [ForceUpdateDialog] show skipped — already showing');
      }
      return;
    }
    _isShowing = true;
    final isForce = info.isForceUpdate;
    if (isForce) {
      LogEventManager.logForceUpdateDialogView(
        currentVersion: info.currentVersion,
        minVersion: info.minVersion,
      );
    } else {
      LogEventManager.logSoftUpdateDialogView(
        currentVersion: info.currentVersion,
        latestVersion: info.latestVersion,
      );
    }
    try {
      await _waitForOverlay();
      if (Get.overlayContext == null) {
        if (kDebugMode) {
          debugPrint(
            '❌ [ForceUpdateDialog] No overlay context — dialog not shown',
          );
        }
        return;
      }
      await Get.generalDialog<void>(
        barrierDismissible: !isForce,
        barrierLabel: 'ForceUpdateDialog',
        barrierColor: Colors.black.withValues(alpha: 0.55),
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, animation, secondaryAnimation) {
          return ForceUpdateDialog(info: info);
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('❌ [ForceUpdateDialog] show failed: $e\n$st');
      }
    } finally {
      _isShowing = false;
    }
  }

  @override
  State<ForceUpdateDialog> createState() => _ForceUpdateDialogState();
}

class _ForceUpdateDialogState extends State<ForceUpdateDialog>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _loop;
  late final AnimationController _shake;
  late final Animation<double> _shellScale;
  late final Animation<double> _shellFade;
  late final Animation<Offset> _shellSlide;
  late final Animation<double> _heroDrop;
  late final Animation<double> _heroFade;
  late final Animation<double> _shakeAnim;
  late final Animation<double> _rocketHover;

  bool _openingStore = false;

  bool get _isForce => widget.info.isForceUpdate;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _shellFade = CurvedAnimation(
      parent: _enter,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _shellScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _enter,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutBack),
      ),
    );
    _shellSlide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _enter,
            curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
          ),
        );
    _heroFade = CurvedAnimation(
      parent: _enter,
      curve: const Interval(0.14, 0.7, curve: Curves.easeOut),
    );
    _heroDrop = Tween<double>(begin: 28.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _enter,
        curve: const Interval(0.14, 0.85, curve: Curves.easeOutBack),
      ),
    );
    _rocketHover = Tween<double>(
      begin: 0,
      end: -6,
    ).animate(CurvedAnimation(parent: _loop, curve: Curves.easeInOut));
    _shakeAnim = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -7), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -7, end: 7), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 7, end: -4), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -4, end: 4), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 4, end: 0), weight: 1),
    ]).animate(CurvedAnimation(parent: _shake, curve: Curves.easeInOut));

    _enter.forward();
  }

  @override
  void dispose() {
    _enter.dispose();
    _loop.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _nudge() {
    _shake
      ..reset()
      ..forward();
  }

  void _onLater() {
    LogEventManager.logAppUpdateSkipClick(
      currentVersion: widget.info.currentVersion,
      latestVersion: widget.info.latestVersion,
    );
    if (_isForce) {
      _nudge();
      return;
    }
    Get.back();
  }

  void _onCloseTap() {
    // → `force_update_dialog_close_click` / `soft_update_dialog_close_click`
    LogEventManager.logClick(
      _isForce ? 'force_update_dialog' : 'soft_update_dialog',
      'close',
    );
    if (_isForce) {
      _nudge();
      return;
    }
    Get.back();
  }

  Future<void> _onUpdateNow() async {
    if (_openingStore) return;
    LogEventManager.logAppUpdateClick(
      updateType: _isForce ? 'force' : 'soft',
      targetVersion: widget.info.latestVersion,
    );
    setState(() => _openingStore = true);
    try {
      // Play Store app on the live listing (browser fallback). No
      // canLaunchUrl gate: on Android 11+ it returns false for https
      // without <queries>, which made the button do nothing.
      await openStoreListing(url: widget.info.updateUrl);
    } finally {
      if (mounted) setState(() => _openingStore = false);
    }
  }

  /// Short label for badge (e.g. 2.0.0 → 2.0, 3.0.0 → 3.0).
  String get _badgeVersion {
    final v = widget.info.displayVersion;
    final parts = v.split('.');
    if (parts.length >= 2) return '${parts[0]}.${parts[1]}';
    return v;
  }

  String get _fullVersion => widget.info.displayVersion;

  @override
  Widget build(BuildContext context) {
    final title = widget.info.customTitle?.trim().isNotEmpty == true
        ? widget.info.customTitle!
        : AppStrings.timeForNewUpdate;
    final message = widget.info.customMessage?.trim().isNotEmpty == true
        ? widget.info.customMessage!
        : AppStrings.forceUpdateDefaultMessage;

    return PopScope(
      canPop: !_isForce,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isForce) _nudge();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_isForce) {
            _nudge();
          } else {
            Get.back();
          }
        },
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: AnimatedBuilder(
              animation: Listenable.merge([_enter, _shake]),
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(_shakeAnim.value, 0),
                  child: FadeTransition(
                    opacity: _shellFade,
                    child: SlideTransition(
                      position: _shellSlide,
                      child: ScaleTransition(scale: _shellScale, child: child),
                    ),
                  ),
                );
              },
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 368.w),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final s = constraints.maxWidth / 368.0;
                      return Padding(
                        padding: EdgeInsets.only(top: 52 * s),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // LAYER 1 — outer pink-peach arch
                            Positioned(
                              top: 52 * s,
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFFFF7DE3),
                                      Color(0xFFFFA3CC),
                                      Color(0xFFFFD7C2),
                                    ],
                                    stops: [0.0, 0.48, 1.0],
                                  ),
                                  borderRadius: BorderRadius.circular(26 * s),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 36 * s,
                                      offset: Offset(0, 18 * s),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // LAYER 2 — blush inner stage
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
                                    center: Alignment(0, 0.16),
                                    radius: 1.05,
                                    colors: [
                                      Color(0xFFFFFFFF),
                                      Color(0xFFFFF1FC),
                                      Color(0xFFFFE0F6),
                                    ],
                                    stops: [0.0, 0.48, 1.0],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFFD746A5,
                                      ).withValues(alpha: 0.14),
                                      blurRadius: 20 * s,
                                      offset: Offset(0, 5 * s),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // HERO — exact HTML SVG rocket / badge / party guy
                            Positioned(
                              top: -64 * s,
                              left: -18 * s,
                              right: -18 * s,
                              child: IgnorePointer(
                                child: AnimatedBuilder(
                                  animation: Listenable.merge([_enter, _loop]),
                                  builder: (context, child) {
                                    return Opacity(
                                      opacity: _heroFade.value,
                                      child: Transform.translate(
                                        offset: Offset(
                                          0,
                                          _heroDrop.value * s +
                                              _rocketHover.value * s,
                                        ),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: SvgPicture.string(
                                    _heroSvg(badgeVersion: _badgeVersion),
                                    width: constraints.maxWidth + 36 * s,
                                    height: 212 * s,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),

                            // LAYER 3 — front pocket
                            Padding(
                              padding: EdgeInsets.only(top: 122 * s),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    height: 32 * s,
                                    child: SvgPicture.string(
                                      _vNotchSvg,
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                  // Pull body up 1px to hide envelope seam (HTML used -mb-[1px]).
                                  Transform.translate(
                                    offset: Offset(0, -1 * s),
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFFFFFFFF),
                                            Color(0xFFFFF5FC),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.vertical(
                                          bottom: Radius.circular(28 * s),
                                        ),
                                      ),
                                      padding: EdgeInsets.fromLTRB(
                                        20 * s,
                                        14 * s,
                                        20 * s,
                                        22 * s,
                                      ),
                                      child: DefaultTextStyle.merge(
                                        style: const TextStyle(
                                          decoration: TextDecoration.none,
                                          decorationColor: Colors.transparent,
                                          decorationThickness: 0,
                                        ),
                                        child: Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                // Flexible + scaleDown: ES/FIL
                                                // badge text is ~50% longer.
                                                Flexible(
                                                  child: _Pill(
                                                    bg: const Color(0xFFFFF0F7),
                                                    ring: const Color(
                                                      0xFFF9BADB,
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Container(
                                                          width: 6 * s,
                                                          height: 6 * s,
                                                          decoration:
                                                              const BoxDecoration(
                                                                color: Color(
                                                                  0xFFFF1E88,
                                                                ),
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                        ),
                                                        SizedBox(width: 6 * s),
                                                        Flexible(
                                                          child: FittedBox(
                                                            fit: BoxFit
                                                                .scaleDown,
                                                            child: Text(
                                                              _isForce
                                                                  ? AppStrings
                                                                        .updateRequiredBadge
                                                                  : AppStrings
                                                                        .updateAvailableBadge,
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    appFontFamily,
                                                                fontSize:
                                                                    11 * s,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w700,
                                                                letterSpacing:
                                                                    0.6,
                                                                color:
                                                                    const Color(
                                                                      0xFFE11D74,
                                                                    ),
                                                                decoration:
                                                                    TextDecoration
                                                                        .none,
                                                              ),
                                                              maxLines: 1,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                SizedBox(width: 8 * s),
                                                _Pill(
                                                  bg: const Color(0xFFFFF6EB),
                                                  ring: const Color(0xFFFFD7A8),
                                                  child: Text(
                                                    'v$_fullVersion',
                                                    style: TextStyle(
                                                      fontFamily: appFontFamily,
                                                      fontSize: 11 * s,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: const Color(
                                                        0xFFD96B00,
                                                      ),
                                                      decoration:
                                                          TextDecoration.none,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: 10 * s),
                                            Text(
                                              title,
                                              textAlign: TextAlign.center,
                                              // Caps RC custom text too.
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: appFontFamily,
                                                fontSize: 20 * s,
                                                fontWeight: FontWeight.w600,
                                                color: const Color(0xFF1A151A),
                                                decoration: TextDecoration.none,
                                                decorationColor:
                                                    Colors.transparent,
                                                decorationThickness: 0,
                                              ),
                                            ),
                                            SizedBox(height: 6 * s),
                                            Text(
                                              message,
                                              textAlign: TextAlign.center,
                                              maxLines: 7,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily: appFontFamily,
                                                fontSize: 13.5 * s,
                                                height: 1.45,
                                                fontWeight: FontWeight.w400,
                                                color: const Color(0xFF665E66),
                                                decoration: TextDecoration.none,
                                                decorationColor:
                                                    Colors.transparent,
                                                decorationThickness: 0,
                                              ),
                                            ),
                                            SizedBox(height: 18 * s),
                                            _UpdateCtaButton(
                                              scale: s,
                                              isLoading: _openingStore,
                                              onTap: _onUpdateNow,
                                            ),
                                            if (!_isForce) ...[
                                              SizedBox(height: 8 * s),
                                              GestureDetector(
                                                onTap: _onLater,
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                child: Padding(
                                                  padding: EdgeInsets.symmetric(
                                                    vertical: 8 * s,
                                                  ),
                                                  child: Text(
                                                    AppStrings.updateLater,
                                                    style: TextStyle(
                                                      fontFamily: appFontFamily,
                                                      fontSize: 14.5 * s,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: const Color(
                                                        0xFF8A7C88,
                                                      ),
                                                      decoration:
                                                          TextDecoration.none,
                                                      decorationColor:
                                                          Colors.transparent,
                                                      decorationThickness: 0,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Close — top-right corner of dialog card (soft only)
                            if (!_isForce)
                              Positioned(
                                top: 8 * s,
                                right: 35 * s,
                                child: GestureDetector(
                                  onTap: _onCloseTap,
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(
                                    width: 28 * s,
                                    height: 28 * s,
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.45,
                                      ),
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
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.bg, required this.ring, required this.child});

  final Color bg;
  final Color ring;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ring.withValues(alpha: 0.85)),
      ),
      child: child,
    );
  }
}

class _UpdateCtaButton extends StatefulWidget {
  const _UpdateCtaButton({
    required this.scale,
    required this.isLoading,
    required this.onTap,
  });

  final double scale;
  final bool isLoading;
  final VoidCallback onTap;

  @override
  State<_UpdateCtaButton> createState() => _UpdateCtaButtonState();
}

class _UpdateCtaButtonState extends State<_UpdateCtaButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shine;

  @override
  void initState() {
    super.initState();
    _shine = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.scale;
    return Material(
      color: AppColors.transparentColor,
      child: InkWell(
        onTap: widget.isLoading ? null : widget.onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          height: 50 * s,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              colors: [Color(0xFFFF12A4), Color(0xFFFF4A68), Color(0xFFFF8600)],
              stops: [0.0, 0.52, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF3A80).withValues(alpha: 0.38),
                blurRadius: 18 * s,
                offset: Offset(0, 8 * s),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!widget.isLoading)
                  AnimatedBuilder(
                    animation: _shine,
                    builder: (context, _) {
                      final x = (_shine.value * 3.8) - 1.4;
                      return Transform.translate(
                        offset: Offset(x * 220 * s, 0),
                        child: Transform(
                          transform: Matrix4.skewX(-0.35),
                          child: Container(
                            width: 90 * s,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(alpha: 0.34),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.isLoading)
                      SizedBox(
                        width: 18 * s,
                        height: 18 * s,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    else
                      Icon(
                        Icons.download_rounded,
                        color: Colors.white,
                        size: 20 * s,
                      ),
                    SizedBox(width: 8 * s),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.isLoading
                              ? AppStrings.openingStore
                              : AppStrings.updateNow,
                          maxLines: 1,
                          style: TextStyle(
                            fontFamily: appFontFamily,
                            fontSize: 15.5 * s,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const String _vNotchSvg = '''
<svg viewBox="0 0 368 32" xmlns="http://www.w3.org/2000/svg">
  <path d="M 0,4 L 184,29 L 368,4 L 368,32 L 0,32 Z" fill="#ffffff"/>
  <path d="M 0,4 L 184,29 L 368,4" fill="none" stroke="#ffffff" stroke-width="3.2"
    stroke-linecap="round" stroke-linejoin="round" opacity="0.95"/>
</svg>
''';

/// Exact hero artwork from the HTML force-update dialog (badge version injected).
String _heroSvg({required String badgeVersion}) {
  final safe = badgeVersion
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  final newLabel = AppStrings.newBadge
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
  return '''
<svg viewBox="0 0 400 232" fill="none" xmlns="http://www.w3.org/2000/svg">
  <defs>
    <radialGradient id="updAura" cx="50%" cy="58%" r="50%">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.96"/>
      <stop offset="65%" stop-color="#ffd9ef" stop-opacity="0.4"/>
      <stop offset="100%" stop-color="#ffe5cc" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="rocketBodyGrad" x1="168" y1="68" x2="232" y2="174" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff2e9c"/>
      <stop offset="52%" stop-color="#ff5370"/>
      <stop offset="100%" stop-color="#ff8a1f"/>
    </linearGradient>
    <linearGradient id="rocketFinGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#e61c82"/>
      <stop offset="100%" stop-color="#a30c56"/>
    </linearGradient>
    <linearGradient id="updGold" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#fff6c2"/>
      <stop offset="50%" stop-color="#ffc33b"/>
      <stop offset="100%" stop-color="#d97b06"/>
    </linearGradient>
    <linearGradient id="flameOuter" x1="200" y1="168" x2="200" y2="206" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ff5e2b"/>
      <stop offset="55%" stop-color="#ffb703"/>
      <stop offset="100%" stop-color="#fff4b8"/>
    </linearGradient>
    <linearGradient id="guyShirtGrad" x1="0%" y1="0%" x2="100%" y2="100%">
      <stop offset="0%" stop-color="#ff2696"/>
      <stop offset="100%" stop-color="#ff7a29"/>
    </linearGradient>
    <filter id="updShadow" x="-20%" y="-20%" width="140%" height="145%">
      <feDropShadow dx="0" dy="6" stdDeviation="4.5" flood-color="#8c1252" flood-opacity="0.18"/>
    </filter>
  </defs>

  <ellipse cx="200" cy="146" rx="124" ry="58" fill="url(#updAura)"/>

  <g>
    <path d="M126 78 C134 64, 148 68, 144 80 C140 87, 150 92, 156 83" stroke="#ffc23d" stroke-width="2.5" stroke-linecap="round" fill="none"/>
    <path d="M254 74 C264 60, 278 65, 273 77 C269 84, 279 89, 286 80" stroke="#ff4da6" stroke-width="2.4" stroke-linecap="round" fill="none"/>
    <polygon points="140,46 148,49 145,56 137,53" fill="#ff2696"/>
    <polygon points="256,46 264,43 267,51 259,54" fill="#ffc23d"/>
    <polygon points="312,118 318,121 315,128 309,125" fill="#ff7a29"/>
    <circle cx="84" cy="112" r="3" fill="#ff52a8"/>
    <circle cx="308" cy="86" r="2.8" fill="#ffc23d"/>
  </g>

  <!-- LEFT: Golden NEW version starburst badge -->
  <g filter="url(#updShadow)">
    <g transform="translate(106, 136) rotate(-10)">
      <path d="M0 -28 C6 -28 9 -23 15 -21 C21 -19 26 -19 28 -13 C30 -7 26 -3 28 3 C30 9 27 15 22 19 C17 23 11 21 6 24 C1 27 -5 27 -10 24 C-15 21 -21 23 -25 18 C-29 13 -27 7 -29 1 C-31 -5 -27 -10 -25 -16 C-23 -22 -17 -21 -11 -23 C-6 -25 -4 -28 0 -28 Z"
        fill="url(#updGold)" stroke="#ffffff" stroke-width="1.6"/>
      <circle cx="0" cy="-1" r="20" fill="#ff2a8e" stroke="#ffe58f" stroke-width="1.4"/>
      <text x="0" y="-4" text-anchor="middle" fill="#ffe899"
        font-family="Poppins, sans-serif" font-size="8.5" font-weight="800" letter-spacing="0.06em">$newLabel</text>
      <text x="0" y="9" text-anchor="middle" fill="#ffffff"
        font-family="Poppins, sans-serif" font-size="13" font-weight="800">v$safe</text>
    </g>
  </g>

  <!-- CENTER: Birthday rocket -->
  <g filter="url(#updShadow)">
    <g opacity="0.96">
      <circle cx="164" cy="196" r="15" fill="#ffffff"/>
      <circle cx="182" cy="192" r="19" fill="#fff7fc"/>
      <circle cx="202" cy="195" r="21" fill="#ffffff"/>
      <circle cx="222" cy="192" r="17" fill="#fff7fc"/>
      <circle cx="238" cy="197" r="13" fill="#ffffff"/>
    </g>

    <g>
      <g transform="translate(200, 166)">
        <path d="M-12 0 C-15 16, -6 28, 0 36 C6 28, 15 16, 12 0 Z" fill="url(#flameOuter)"/>
        <path d="M-6 0 C-7 10, -3 18, 0 23 C3 18, 7 10, 6 0 Z" fill="#ffffff" opacity="0.9"/>
      </g>

      <path d="M170 132 C152 140, 146 156, 150 172 C158 164, 166 162, 174 162 Z"
        fill="url(#rocketFinGrad)" stroke="#ffd4eb" stroke-width="1.2" stroke-linejoin="round"/>
      <path d="M230 132 C248 140, 254 156, 250 172 C242 164, 234 162, 226 162 Z"
        fill="url(#rocketFinGrad)" stroke="#ffd4eb" stroke-width="1.2" stroke-linejoin="round"/>

      <path d="M182 162 L218 162 L213 171 L187 171 Z" fill="#8f0d4c"/>

      <path d="M200 62 C222 76, 234 106, 232 146 L224 164 L176 164 L168 146 C166 106, 178 76, 200 62 Z"
        fill="url(#rocketBodyGrad)" stroke="#ffffff" stroke-width="1.8" stroke-linejoin="round"/>

      <path d="M180 96 C176 112, 176 130, 180 146" stroke="#ffffff" stroke-width="3.2"
        stroke-linecap="round" opacity="0.35"/>

      <g transform="translate(200, 62) rotate(-6)">
        <path d="M0 -30 L14 2 C6 5, -6 5, -14 2 Z" fill="#ff2e93" stroke="#ffe58f"
          stroke-width="1.3" stroke-linejoin="round"/>
        <path d="M-7 -12 L9 -7" stroke="url(#updGold)" stroke-width="2.6" stroke-linecap="round"/>
        <circle cx="0" cy="-32" r="5" fill="url(#updGold)"/>
      </g>

      <circle cx="200" cy="118" r="22" fill="#ffffff" stroke="#ffe0ef" stroke-width="2.5"/>
      <circle cx="200" cy="118" r="17.5" fill="#fff2f9"/>
      <path d="M200 127 V110 M193 116 L200 109 L207 116" stroke="#eb1c84" stroke-width="3.4"
        stroke-linecap="round" stroke-linejoin="round" fill="none"/>
    </g>
  </g>

  <!-- RIGHT: Cheering party-hat guy -->
  <g filter="url(#updShadow)">
    <ellipse cx="292" cy="196" rx="18" ry="4.2" fill="#9c1c64" opacity="0.16"/>
    <g transform="translate(292, 160)">
      <path d="M-4 16 L-9 30" stroke="#5e3366" stroke-width="4" stroke-linecap="round"/>
      <path d="M4 16 L9 30" stroke="#5e3366" stroke-width="4" stroke-linecap="round"/>
      <ellipse cx="-10.5" cy="31" rx="4.2" ry="2.2" fill="#ff2e93"/>
      <ellipse cx="10.5" cy="31" rx="4.2" ry="2.2" fill="#ff2e93"/>
      <rect x="-10" y="0" width="20" height="19" rx="8.5" fill="url(#guyShirtGrad)"/>
      <path d="M8 6 Q17 -1 15 -13" stroke="#ffe0c8" stroke-width="3.8" stroke-linecap="round" fill="none"/>
      <circle cx="15" cy="-14" r="2.8" fill="#ffe0c8"/>
      <path d="M-8 6 Q-18 0 -20 -9" stroke="#ffe0c8" stroke-width="3.8" stroke-linecap="round" fill="none"/>
      <line x1="-20" y1="-9" x2="-28" y2="-23" stroke="#e59d23" stroke-width="2.2" stroke-linecap="round"/>
      <path d="M-28 -31 L-26.2 -25.8 L-21 -24 L-26.2 -22.2 L-28 -17 L-29.8 -22.2 L-35 -24 L-29.8 -25.8 Z" fill="#ffc23d"/>
      <circle cx="0" cy="-11" r="11" fill="#ffe0c8" stroke="#f0b692" stroke-width="1"/>
      <path d="M-5.2 -12 Q-3.4 -14.4 -1.6 -12" stroke="#2c1d26" stroke-width="1.5" stroke-linecap="round" fill="none"/>
      <path d="M1.6 -12 Q3.4 -14.4 5.2 -12" stroke="#2c1d26" stroke-width="1.5" stroke-linecap="round" fill="none"/>
      <path d="M-3.5 -7 Q0 -3.5 3.5 -7" stroke="#c2415c" stroke-width="1.6" stroke-linecap="round" fill="none"/>
      <circle cx="-6.5" cy="-9" r="1.8" fill="#ff96b8" opacity="0.65"/>
      <circle cx="6.5" cy="-9" r="1.8" fill="#ff96b8" opacity="0.65"/>
      <path d="M0 -33 L8.5 -19 L-8.5 -19 Z" fill="#ff3c96" stroke="#ffe599" stroke-width="1" stroke-linejoin="round"/>
      <path d="M-4 -25 L4 -23" stroke="#ffd24c" stroke-width="1.8"/>
      <circle cx="0" cy="-34.5" r="3" fill="url(#updGold)"/>
    </g>
  </g>

  <g>
    <path d="M158 58 C159.5 65, 161 67, 168 68.5 C161 70, 159.5 72, 158 79 C156.5 72, 155 70, 148 68.5 C155 67, 156.5 65, 158 58 Z" fill="#ffcf33"/>
    <path d="M248 56 C249.2 62, 250.8 63.8, 257 65 C250.8 66.2, 249.2 68, 248 74 C246.8 68, 245.2 66.2, 239 65 C245.2 63.8, 246.8 62, 248 56 Z" fill="#ff4da6"/>
    <path d="M98 176 C99 180.5, 100 181.5, 104.5 182.5 C100 183.5, 99 184.5, 98 189 C97 184.5, 96 183.5, 91.5 182.5 C96 181.5, 97 180.5, 98 176 Z" fill="#ffcf33"/>
  </g>
</svg>
''';
}
