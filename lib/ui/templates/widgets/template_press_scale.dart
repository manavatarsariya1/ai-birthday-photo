import '../../../utils/config_packages.dart';

/// Shows a template tile being "pressed": while the finger stays down it
/// slowly shrinks a little and darkens slightly, so the user feels that
/// holding does something (the preview opens at the long-press point).
/// Lifting the finger, or starting to scroll, springs it back.
///
/// [forcePressed] lets the one-time guide press the tile itself (ghost
/// finger demo, and the user's hold on the lit tile above the overlay).
class TemplatePressScale extends StatefulWidget {
  const TemplatePressScale({
    super.key,
    required this.child,
    this.borderRadius,
    this.forcePressed,
  });

  final Widget child;
  final BorderRadius? borderRadius;
  final ValueListenable<bool>? forcePressed;

  @override
  State<TemplatePressScale> createState() => _TemplatePressScaleState();
}

class _TemplatePressScaleState extends State<TemplatePressScale>
    with SingleTickerProviderStateMixin {
  /// About the long-press time, so it is fully down when the preview opens.
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
    reverseDuration: const Duration(milliseconds: 200),
  );

  Offset? _downAt;

  @override
  void initState() {
    super.initState();
    widget.forcePressed?.addListener(_onForce);
  }

  @override
  void didUpdateWidget(TemplatePressScale old) {
    super.didUpdateWidget(old);
    if (old.forcePressed != widget.forcePressed) {
      old.forcePressed?.removeListener(_onForce);
      widget.forcePressed?.addListener(_onForce);
    }
  }

  void _onForce() {
    if (widget.forcePressed?.value == true) {
      _press.forward();
    } else {
      _press.reverse();
    }
  }

  void _down(PointerDownEvent e) {
    _downAt = e.position;
    _press.forward();
  }

  void _move(PointerMoveEvent e) {
    // Finger is scrolling the grid, not holding: let go.
    if (_downAt != null && (e.position - _downAt!).distance > 12) {
      _release();
    }
  }

  void _release([PointerEvent? _]) {
    _downAt = null;
    _press.reverse();
  }

  @override
  void dispose() {
    widget.forcePressed?.removeListener(_onForce);
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedBuilder(
        animation: _press,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_press.value);
          return Transform.scale(
            scale: 1 - 0.06 * t,
            child: Stack(
              fit: StackFit.expand,
              children: [
                child!,
                if (t > 0)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: widget.borderRadius,
                        color: AppColors.blackColor.withValues(alpha: 0.14 * t),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}
