import 'package:flutter/widgets.dart';

import '../log_event_manager.dart';

/// Tells screens when they become visible again. Registered once in
/// `GetMaterialApp.navigatorObservers`.
///
/// Typed to [PageRoute] on purpose: closing a dialog or bottom sheet does not
/// count as the screen "coming back", only closing a full screen on top does.
final RouteObserver<PageRoute<dynamic>> analyticsRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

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
/// * `{screen}_view` is logged every time the screen becomes visible (never
///   from build):
///   - when it opens (`entry: open`, from [initState]),
///   - when the user comes back to it after a screen on top of it closed
///     (`entry: return`).
/// * `{screen}_back_click` with `source=system` is logged when the Android
///   back button / gesture is pressed while this screen is on top.
/// * App-bar back / close buttons call [logBackClick] (`source=button`).
mixin ScreenAnalyticsMixin<T extends StatefulWidget> on State<T>
    implements RouteAware {
  /// Key from `AnalyticsScreen`. Read on every event, so it may change while
  /// the screen is open (e.g. onboarding page number).
  String get analyticsScreenName;

  /// Extra params for the view event.
  Map<String, dynamic>? get analyticsViewParams => null;

  /// Return false while the system back should not count for this screen
  /// (e.g. Home while one of its tabs is showing — the tab logs it).
  bool get canLogSystemBack => true;

  /// Return false while this screen is not the visible part of its route, so
  /// coming back to the route does not log it (e.g. Home while one of its
  /// tabs is showing — the tab logs its own view).
  bool get canLogReturnView => true;

  late final _SystemBackObserver _systemBackObserver = _SystemBackObserver(
    _onSystemBack,
  );

  PageRoute<dynamic>? _analyticsRoute;

  @override
  void initState() {
    super.initState();
    logAnalyticsView(entry: 'open');
    WidgetsBinding.instance.addObserver(_systemBackObserver);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && !identical(route, _analyticsRoute)) {
      if (_analyticsRoute != null) analyticsRouteObserver.unsubscribe(this);
      _analyticsRoute = route;
      analyticsRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    analyticsRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(_systemBackObserver);
    super.dispose();
  }

  /// Logs `{screen}_view`. Screens call it themselves when part of the screen
  /// becomes visible without a route change (e.g. switching back to a tab).
  void logAnalyticsView({String entry = 'open'}) {
    LogEventManager.logScreenView(analyticsScreenName, {
      ...?analyticsViewParams,
      'entry': entry,
    });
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

  // ── RouteAware ───────────────────────────────────────────────────────────

  /// A full screen on top of this one closed: this screen is visible again.
  @override
  void didPopNext() {
    if (!mounted || !canLogReturnView) return;
    logAnalyticsView(entry: 'return');
  }

  /// Already logged from [initState].
  @override
  void didPush() {}

  @override
  void didPop() {}

  @override
  void didPushNext() {}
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
