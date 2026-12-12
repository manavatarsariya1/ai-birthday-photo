import '../../../utils/config_packages.dart';
import 'template_peek_preview.dart';

/// One-time "press & hold to preview" guide on the Templates screen.
///
/// 1. The screen goes dark except the first template (spotlight). Every
///    touch outside it is blocked and nothing scrolls.
/// 2. A ghost finger glides onto the template, presses it, the theme border fills up
///    and the real preview popup opens by itself, then closes.
/// 3. A pill asks "Your turn — press & hold this template" (with Skip).
///    Holding the lit template opens its preview and ends the guide.
///
/// Shown once in total (Photo / Video / Card all count). If the screen
/// closes before the user finishes, it shows again next time.
class TemplateHoldGuide {
  TemplateHoldGuide._();

  static OverlayEntry? _entry;
  static Object? _owner;

  static bool get shouldShow =>
      !PrefService.getBool(PrefService.hasSeenTemplateHoldGuide);

  static bool get isShowing => _entry != null;

  /// Bumped by the "?" button on the Templates header; the visible grid
  /// listens and plays the guide again.
  static final ValueNotifier<int> replayRequest = ValueNotifier(0);

  /// True while the lit template should look pressed (demo hold, or the
  /// user holding it). The first grid tile listens and shrinks.
  static final ValueNotifier<bool> tilePressed = ValueNotifier(false);

  static void requestReplay() {
    if (isShowing) return;
    LogEventManager.logEvent('template_hold_guide_replay_click');
    replayRequest.value++;
  }

  /// Shows the guide around the widget of [tileKey]. Returns false when it
  /// can't (already shown / seen, or the tile isn't fully on screen).
  ///
  /// [onDemoPreview] opens the preview for the auto demo, [onLongPress] for
  /// the user's own hold.
  static bool show({
    required BuildContext context,
    required Object owner,
    required GlobalKey tileKey,
    required VoidCallback onDemoPreview,
    required VoidCallback onLongPress,

    /// Replay from the "?" button: shows even if already seen.
    bool force = false,

    /// The demo template is a video: its preview stays open until the
    /// video has really played a few seconds.
    bool isVideoDemo = false,
  }) {
    if (isShowing || (!force && !shouldShow)) return false;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return false;

    // Tile position inside the overlay itself. The app wraps the navigator
    // in a SafeArea, so screen (global) coordinates would be off by the
    // status bar height.
    Rect? measure() {
      final box = tileKey.currentContext?.findRenderObject();
      final overlayBox = overlay.context.findRenderObject();
      if (box is! RenderBox || !box.hasSize || !box.attached) return null;
      if (overlayBox is! RenderBox || !overlayBox.hasSize) return null;
      final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
      return topLeft & box.size;
    }

    final rect = measure();
    final overlayBox = overlay.context.findRenderObject();
    if (rect == null || overlayBox is! RenderBox) return false;
    if (rect.top < 0 || rect.bottom > overlayBox.size.height) return false;

    final route = ModalRoute.of(context);
    _owner = owner;
    _entry = OverlayEntry(
      builder: (_) => _HoldGuideOverlay(
        hole: rect,
        measure: measure,
        // Another screen opened on top (not our own demo preview): hide.
        isRouteCovered: () =>
            route != null && !route.isCurrent && !TemplatePeekPreview.isOpen,
        onDemoPreview: onDemoPreview,
        isVideoDemo: isVideoDemo,
        onLongPress: () {
          dismiss(completed: true, action: 'hold');
          onLongPress();
        },
        onSkip: () => dismiss(completed: true, action: 'skip'),
        onOutside: () => dismiss(completed: true, action: 'outside'),
      ),
    );
    overlay.insert(_entry!);
    LogEventManager.logEvent('template_hold_guide_show');
    return true;
  }

  /// Removes the guide. [completed] marks it as seen so it never shows
  /// again. With [owner] set, only removes a guide that [owner] opened.
  static void dismiss({bool completed = false, String? action, Object? owner}) {
    if (_entry == null) return;
    if (owner != null && owner != _owner) return;
    tilePressed.value = false;
    _entry?.remove();
    _entry = null;
    _owner = null;
    if (completed) {
      PrefService.setValue(PrefService.hasSeenTemplateHoldGuide, true);
      LogEventManager.logEvent('template_hold_guide_done', {
        'action': action ?? '',
      });
    }
  }
}

enum _Phase { intro, glide, hold, preview, release, yourTurn }

class _HoldGuideOverlay extends StatefulWidget {
  const _HoldGuideOverlay({
    required this.hole,
    required this.measure,
    required this.isRouteCovered,
    required this.onDemoPreview,
    required this.onLongPress,
    required this.onSkip,
    required this.onOutside,
    this.isVideoDemo = false,
  });

  final bool isVideoDemo;

  final Rect hole;

  /// Current tile rect in overlay coordinates (null if gone).
  final Rect? Function() measure;
  final bool Function() isRouteCovered;
  final VoidCallback onDemoPreview;
  final VoidCallback onLongPress;
  final VoidCallback onSkip;

  /// Tap outside the template in the "Your turn" step: closes the guide.
  final VoidCallback onOutside;

  @override
  State<_HoldGuideOverlay> createState() => _HoldGuideOverlayState();
}

class _HoldGuideOverlayState extends State<_HoldGuideOverlay>
    with TickerProviderStateMixin {
  _Phase _phase = _Phase.intro;
  bool _alive = true;

  /// Soft pulse for the lit border and the pill dot.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  /// Hold progress (0 → 1): fills the theme border around the template
  /// during the demo and the user's own hold. Full = preview opens.
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
    reverseDuration: const Duration(milliseconds: 220),
  );

  /// The user's own finger is down on the template (Your turn step).
  bool _userHolding = false;
  DateTime _downAt = DateTime.now();

  void _onUserDown(PointerDownEvent _) {
    if (_phase != _Phase.yourTurn) return;
    _userHolding = true;
    TemplateHoldGuide.tilePressed.value = true;
    _downAt = DateTime.now();
    setState(() {});
    _ring.forward().whenComplete(() {
      if (!_userHolding || !mounted || _ring.value < 1) return;
      _userHolding = false;
      TemplateHoldGuide.tilePressed.value = false;
      HapticFeedback.mediumImpact();
      widget.onLongPress();
    });
  }

  void _onUserUp(PointerEvent _) {
    if (!_userHolding) return;
    _userHolding = false;
    TemplateHoldGuide.tilePressed.value = false;
    final quick = DateTime.now().difference(_downAt).inMilliseconds < 250;
    _ring.reverse();
    if (mounted) setState(() {});
    if (quick) AppToast.showInfo('holdToPreview'.tr);
  }

  @override
  void initState() {
    super.initState();
    _pulse.addListener(_checkCovered);
    _runDemo();
  }

  late Rect _hole = widget.hole;

  void _checkCovered() {
    // Follow the tile if the layout moved under the guide.
    final now = widget.measure();
    if (now != null && now != _hole && mounted) {
      setState(() => _hole = now);
    }
    if (widget.isRouteCovered()) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => TemplateHoldGuide.dismiss(),
      );
    }
  }

  Future<bool> _wait(int ms) async {
    await Future.delayed(Duration(milliseconds: ms));
    return _alive && mounted;
  }

  void _set(_Phase p) {
    if (_alive && mounted) setState(() => _phase = p);
  }

  Future<void> _runDemo() async {
    if (!await _wait(450)) return;
    _set(_Phase.glide);
    if (!await _wait(650)) return;
    _set(_Phase.hold);
    TemplateHoldGuide.tilePressed.value = true;
    _ring.forward(from: 0);
    HapticFeedback.lightImpact();
    if (!await _wait(700)) return;
    _set(_Phase.preview);
    widget.onDemoPreview();
    if (widget.isVideoDemo) {
      // Video: wait for it to really start (up to 6s on a slow network),
      // then let it play ~3.5s so the user sees it move. Stops early if
      // the user closes the preview.
      var playingTicks = 0;
      for (var i = 0; i < 95; i++) {
        if (!await _wait(100)) return;
        if (i > 2 && !TemplatePeekPreview.isOpen) break;
        if (TemplatePeekPreview.isVideoPlaying) {
          if (++playingTicks >= 35) break;
        } else if (i >= 60) {
          break; // Never started: don't hold the guide forever.
        }
      }
    } else {
      // Photo / card: keep it open ~1.9s, or less if the user closes it.
      for (var i = 0; i < 19; i++) {
        if (!await _wait(100)) return;
        if (i > 2 && !TemplatePeekPreview.isOpen) break;
      }
    }
    TemplatePeekPreview.closeIfOpen();
    TemplateHoldGuide.tilePressed.value = false;
    // Border back to empty at once (the guide is hidden now): no "un-fill"
    // animation when it shows again. Filling it is the user's own hold.
    _ring.stop();
    _ring.value = 0;
    // Show the guide again only once the popup has fully closed (its own
    // 280 ms close animation), so two dark layers never animate together.
    for (var i = 0; i < 20 && TemplatePeekPreview.isOpen; i++) {
      if (!await _wait(50)) return;
    }
    if (!await _wait(300)) return;
    _set(_Phase.release);
    if (!await _wait(350)) return;
    _set(_Phase.yourTurn);
  }

  @override
  void dispose() {
    _alive = false;
    _pulse.dispose();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The real preview popup is on screen (it has its own dark backdrop):
    // the guide is hidden and lets every touch through, so the popup's
    // buttons work whatever the overlay order is. It stays built (not
    // removed), so coming back is one smooth fade — no rebuild, no replayed
    // fade-in.
    final hidden = _phase == _Phase.preview;
    return IgnorePointer(
      ignoring: hidden,
      child: AnimatedOpacity(
        opacity: hidden ? 0 : 1,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: _guideBody(context),
      ),
    );
  }

  Widget _guideBody(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    // The dark layer is cut exactly to the template (same 16 corner as the
    // tile), so no white page shows around it. The theme border is drawn
    // just outside the template, on the dark area.
    final hole = _hole;
    final radius = 16.r;
    final gap = 7.r;
    final borderRect = _hole.inflate(gap);
    final center = _hole.center;
    final pressing = _phase == _Phase.hold || _userHolding;
    final ghostVisible = _phase == _Phase.glide || _phase == _Phase.hold;
    // Starts a bit below-right of the tile, then glides to its centre.
    final ghostPos = _phase == _Phase.intro
        ? center + Offset(54.r, 72.r)
        : center;
    final userTurn = _phase == _Phase.yourTurn;

    return Material(
      type: MaterialType.transparency,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 280),
        builder: (context, t, child) => Opacity(opacity: t, child: child),
        child: Stack(
          children: [
            // Dark layer with a hole; swallows every touch / scroll outside.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Demo: blocked. "Your turn": a tap outside closes it.
                onTap: userTurn ? widget.onOutside : () {},
                onLongPress: () {},
                onVerticalDragStart: (_) {},
                onHorizontalDragStart: (_) {},
                child: CustomPaint(
                  painter: _SpotlightPainter(
                    hole: hole,
                    radius: radius,
                    color: AppColors.blackColor.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),

            // The lit template: the only place that reacts (after the demo).
            Positioned.fromRect(
              rect: borderRect,
              child: Listener(
                onPointerDown: _onUserDown,
                onPointerUp: _onUserUp,
                onPointerCancel: _onUserUp,
                child: GestureDetector(
                  // Keeps drags on the template from scrolling the grid.
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) {},
                  onHorizontalDragStart: (_) {},
                  child: AnimatedBuilder(
                    animation: _ring,
                    builder: (context, _) => CustomPaint(
                      painter: _HoldBorderPainter(
                        progress: _ring.value,
                        radius: radius + gap,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Ghost finger (white dot).
            AnimatedPositioned(
              duration: const Duration(milliseconds: 550),
              curve: Curves.easeOutCubic,
              left: ghostPos.dx - 30.r,
              top: ghostPos.dy - 30.r,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: ghostVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 240),
                  child: _GhostTouch(holding: pressing),
                ),
              ),
            ),

            // "Your turn" pill with Skip, above the bottom bar.
            Positioned(
              left: 16.w,
              right: 16.w,
              bottom: pad.bottom + 84.h,
              child: AnimatedSlide(
                offset: userTurn ? Offset.zero : const Offset(0, 0.4),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: userTurn ? 1 : 0,
                  duration: const Duration(milliseconds: 260),
                  child: IgnorePointer(
                    ignoring: !userTurn,
                    child: Center(child: _yourTurnPill(screen)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _yourTurnPill(Size screen) {
    return Container(
      constraints: BoxConstraints(maxWidth: screen.width - 32.w),
      padding: EdgeInsets.fromLTRB(16.w, 9.h, 6.w, 9.h),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.blackColor.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => Opacity(
              opacity: 0.45 + 0.55 * _pulse.value,
              child: Container(
                width: 8.r,
                height: 8.r,
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Flexible(
            child: Text(
              'yourTurnHoldTemplate'.tr,
              maxLines: 2,
              style: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.blackColor,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            width: 1,
            height: 16.h,
            color: AppColors.blackColor.withValues(alpha: 0.12),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onSkip,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              child: Text(
                'skip'.tr,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.blackColor.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// White "finger" dot; while [holding], it shrinks and a pink→orange ring
/// fills around it.
class _GhostTouch extends StatelessWidget {
  const _GhostTouch({required this.holding});

  final bool holding;

  @override
  Widget build(BuildContext context) {
    final size = 60.r;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedScale(
            scale: holding ? 0.82 : 1,
            duration: const Duration(milliseconds: 200),
            child: Container(
              width: 28.r,
              height: 28.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.whiteColor.withValues(alpha: 0.92),
                border: Border.all(color: AppColors.whiteColor, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.blackColor.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Theme (pink → orange) border around the template that draws itself
/// along the edge as [progress] goes 0 → 1, over a faint track.
class _HoldBorderPainter extends CustomPainter {
  _HoldBorderPainter({required this.progress, required this.radius});

  final double progress;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 3.5;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    if (progress <= 0) return;
    // Soft glow that grows with the hold.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 4
        ..color = AppColors.primaryPink.withValues(alpha: 0.25 * progress)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    // Start at the top centre and go clockwise.
    final path = Path()
      ..moveTo(rect.center.dx, rect.top)
      ..lineTo(rect.right - radius, rect.top)
      ..arcToPoint(
        Offset(rect.right, rect.top + radius),
        radius: Radius.circular(radius),
      )
      ..lineTo(rect.right, rect.bottom - radius)
      ..arcToPoint(
        Offset(rect.right - radius, rect.bottom),
        radius: Radius.circular(radius),
      )
      ..lineTo(rect.left + radius, rect.bottom)
      ..arcToPoint(
        Offset(rect.left, rect.bottom - radius),
        radius: Radius.circular(radius),
      )
      ..lineTo(rect.left, rect.top + radius)
      ..arcToPoint(
        Offset(rect.left + radius, rect.top),
        radius: Radius.circular(radius),
      )
      ..lineTo(rect.center.dx, rect.top);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = AppColors.primaryGradient.createShader(Offset.zero & size);
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_HoldBorderPainter old) =>
      old.progress != progress || old.radius != radius;
}

/// Fills the screen with [color] except a rounded hole at [hole].
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.hole,
    required this.radius,
    required this.color,
  });

  final Rect hole;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(hole, Radius.circular(radius)));
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.radius != radius || old.color != color;
}
