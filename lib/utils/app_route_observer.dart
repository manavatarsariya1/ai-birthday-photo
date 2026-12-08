import 'package:flutter/material.dart';

/// Shared navigator observer so widgets can pause when covered by another route
/// (e.g. Home video under Paywall) and resume when that route is popped.
class AppRouteObserver {
  AppRouteObserver._();

  static final RouteObserver<ModalRoute<void>> instance =
      RouteObserver<ModalRoute<void>>();

  /// Full screens only (dialogs / bottom sheets are not PageRoutes), so a
  /// dialog over a screen does not count as "another screen on top".
  static final RouteObserver<PageRoute<dynamic>> pages =
      RouteObserver<PageRoute<dynamic>>();
}
