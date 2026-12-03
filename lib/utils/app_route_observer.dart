import 'package:flutter/material.dart';

/// Shared navigator observer so widgets can pause when covered by another route
/// (e.g. Home video under Paywall) and resume when that route is popped.
class AppRouteObserver {
  AppRouteObserver._();

  static final RouteObserver<ModalRoute<void>> instance =
      RouteObserver<ModalRoute<void>>();
}
