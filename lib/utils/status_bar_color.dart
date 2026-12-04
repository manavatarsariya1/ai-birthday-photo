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
class StatusBarColor extends StatefulWidget {
  final Color color;
  final Widget child;

  const StatusBarColor({super.key, required this.color, required this.child});

  @override
  State<StatusBarColor> createState() => _StatusBarColorState();
}

class _StatusBarColorState extends State<StatusBarColor> with RouteAware {
  ModalRoute<void>? _route;

  void _apply() => statusBarBgColor.value = widget.color;
  void _reset() => statusBarBgColor.value = AppColors.whiteColor;

  @override
  void initState() {
    super.initState();
    _apply();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null && route != _route) {
      if (_route != null) AppRouteObserver.instance.unsubscribe(this);
      _route = route;
      AppRouteObserver.instance.subscribe(this, route);
    }
  }

  @override
  void didUpdateWidget(covariant StatusBarColor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color && (_route?.isCurrent ?? true)) {
      _apply();
    }
  }

  // Another screen opened on top → white again.
  @override
  void didPushNext() => _reset();

  // Came back to this screen → our colour.
  @override
  void didPopNext() => _apply();

  @override
  void dispose() {
    AppRouteObserver.instance.unsubscribe(this);
    // Only reset if we're still the one that set it.
    if (statusBarBgColor.value == widget.color) _reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
