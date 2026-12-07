import 'package:flutter/widgets.dart';

import '../log_event_manager.dart';

/// Screen view + back tracking for a screen's [State].
///
/// ```dart
/// class _HomeScreenState extends State<HomeScreen>
///     with ScreenAnalyticsMixin<HomeScreen> {
///   @override
///   String get analyticsScreenName => AnalyticsScreen.home;
/// }
/// ```
///
/// * `{screen}_view` is logged once from [initState] (never from build).
/// * `{screen}_back_click` with `source=system` is logged when the Android
///   back button / gesture is pressed while this screen is on top.
/// * App-bar back / close buttons call [logBackClick] (`source=button`).
mixin ScreenAnalyticsMixin<T extends StatefulWidget> on State<T> {
  /// Key from `AnalyticsScreen`. Read on every event, so it may change while
  /// the screen is open (e.g. onboarding page number).
  String get analyticsScreenName;

  /// Extra params for the view event.
  Map<String, dynamic>? get analyticsViewParams => null;

  /// Return false while the system back should not count for this screen
  /// (e.g. Home while one of its tabs is showing — the tab logs it).
  bool get canLogSystemBack => true;

  late final _SystemBackObserver _systemBackObserver = _SystemBackObserver(
    _onSystemBack,
  );

  @override
  void initState() {
    super.initState();
    LogEventManager.logScreenView(analyticsScreenName, analyticsViewParams);
    WidgetsBinding.instance.addObserver(_systemBackObserver);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_systemBackObserver);
    super.dispose();
  }

  /// Call from the screen's back / close button before leaving.
  void logBackClick() => LogEventManager.logBackClick(analyticsScreenName);

  void _onSystemBack() {
    if (!mounted || !canLogSystemBack) return;
    // A dialog or bottom sheet on top gets the back press, not this screen.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    LogEventManager.logBackClick(
      analyticsScreenName,
      source: BackSource.system,
    );
  }
}

/// Sees the system back before the Navigator does and never consumes it.
class _SystemBackObserver with WidgetsBindingObserver {
  _SystemBackObserver(this._onBack);

  final VoidCallback _onBack;

  @override
  Future<bool> didPopRoute() async {
    _onBack();
    return false;
  }
}
