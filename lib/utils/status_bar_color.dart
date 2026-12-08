import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_route_observer.dart';

/// Colour of the strip behind the status bar (time, battery, …).
/// White app-wide; a screen can change it with [StatusBarColor].
final ValueNotifier<Color> statusBarBgColor = ValueNotifier<Color>(
  AppColors.whiteColor,
);

/// Gives the status bar strip [color] while this screen is the one on top,
/// and puts it back to white when another screen opens over it or it closes.
/// Dialogs / bottom sheets over the screen keep [color].
class StatusBarColor extends StatefulWidget {
  final Color color;
  final Widget child;

  const StatusBarColor({super.key, required this.color, required this.child});

  @override
  State<StatusBarColor> createState() => _StatusBarColorState();
}

class _StatusBarColorState extends State<StatusBarColor> with RouteAware {
  /// Screens using [StatusBarColor] that are alive, oldest first. Used so a
  /// coloured screen replacing another (Splash → Language → Onboarding)
  /// keeps its colour when the old one is disposed after it.
  static final List<_StatusBarColorState> _alive = [];

  PageRoute<dynamic>? _route;

  /// True while another full screen is on top of this one.
  bool _covered = false;

  void _apply() => statusBarBgColor.value = widget.color;
  void _reset() => statusBarBgColor.value = AppColors.whiteColor;

  @override
  void initState() {
    super.initState();
    _alive.add(this);
    _apply();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _route) {
      if (_route != null) AppRouteObserver.pages.unsubscribe(this);
      _route = route;
      AppRouteObserver.pages.subscribe(this, route);
    }
  }

  @override
  void didUpdateWidget(covariant StatusBarColor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color && (_route?.isCurrent ?? true)) {
      _apply();
    }
  }

  // Another full screen opened on top → white again (not for dialogs).
  @override
  void didPushNext() {
    _covered = true;
    _reset();
  }

  // Came back to this screen → our colour.
  @override
  void didPopNext() {
    _covered = false;
    _apply();
  }

  @override
  void dispose() {
    AppRouteObserver.pages.unsubscribe(this);
    _alive.remove(this);
    // Another coloured screen still visible (e.g. it just replaced this
    // one) → keep its colour; otherwise back to white.
    _StatusBarColorState? visible;
    for (final s in _alive.reversed) {
      if (!s._covered && (s._route?.isActive ?? true)) {
        visible = s;
        break;
      }
    }
    if (visible != null) {
      visible._apply();
    } else {
      _reset();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
