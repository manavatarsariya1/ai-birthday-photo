import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import 'log_event_manager.dart';

/// App-wide internet gate.
///
/// While there is no internet the No Internet screen stays on top of
/// everything and the user can't go past it. It closes by itself as soon as
/// the connection is back.
///
/// "Online" means a real connection: Wi-Fi / mobile data is on AND a host
/// can be reached (Wi-Fi without internet counts as offline).
class ConnectivityService {
  ConnectivityService._();

  /// Current state. Starts optimistic; [init] checks right away.
  static final RxBool isOnline = true.obs;

  /// Set by the No Internet screen while it is mounted.
  static bool isBlockerVisible = false;

  static const Duration _recheckInterval = Duration(seconds: 3);
  static const Duration _lookupTimeout = Duration(seconds: 3);
  static const List<String> _probeHosts = ['google.com', 'cloudflare.com'];

  static StreamSubscription<List<ConnectivityResult>>? _subscription;
  static Timer? _recheckTimer;
  static Future<bool>? _inFlight;
  static Completer<void>? _onlineWaiter;
  static bool _pushScheduled = false;

  /// Call once from main(). Safe before runApp: the screen is pushed once
  /// the navigator exists.
  static Future<void> init() async {
    _subscription ??= Connectivity().onConnectivityChanged.listen(
      (_) => refresh(),
    );
    // Wi-Fi can stay "connected" while the internet drops in the background
    // (no connectivity event fires), so re-check every time the app resumes.
    _lifecycleListener ??= AppLifecycleListener(onResume: refresh);
    await refresh();
  }

  static AppLifecycleListener? _lifecycleListener;

  /// Re-checks the connection and updates the gate. Concurrent calls share
  /// one check.
  static Future<bool> refresh() {
    return _inFlight ??= _check().whenComplete(() => _inFlight = null);
  }

  /// Resolves when the device is online (immediately if it already is).
  /// Used by the splash flow so nothing loads while offline.
  static Future<void> waitUntilOnline() async {
    if (await refresh()) return;
    _onlineWaiter ??= Completer<void>();
    return _onlineWaiter!.future;
  }

  /// Called on every route change: if something navigated away while
  /// offline (e.g. offAllNamed), put the No Internet screen back on top.
  static void onRouteChanged() {
    if (isOnline.value) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showBlocker());
  }

  static Future<bool> _check() async {
    final online = await _hasInternet();
    _apply(online);
    return online;
  }

  static Future<bool> _hasInternet() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.isEmpty ||
          results.every((r) => r == ConnectivityResult.none)) {
        return false;
      }
    } catch (_) {
      // Plugin error → fall through to the real reachability check.
    }
    for (final host in _probeHosts) {
      try {
        final found = await InternetAddress.lookup(
          host,
        ).timeout(_lookupTimeout);
        if (found.isNotEmpty && found.first.rawAddress.isNotEmpty) {
          return true;
        }
      } catch (_) {
        // Try the next host.
      }
    }
    return false;
  }

  static void _apply(bool online) {
    final wasOnline = isOnline.value;
    isOnline.value = online;
    if (kDebugMode && wasOnline != online) {
      debugPrint('🌐 [Connectivity] ${online ? 'online' : 'OFFLINE'}');
    }

    if (online) {
      _recheckTimer?.cancel();
      _recheckTimer = null;
      _onlineWaiter?.complete();
      _onlineWaiter = null;
      if (!wasOnline) LogEventManager.logNoInternetRestored();
      // The No Internet screen closes itself when isOnline turns true.
      return;
    }

    // Offline: no connectivity event fires when Wi-Fi stays connected but
    // the internet comes back, so keep checking while blocked.
    _recheckTimer ??= Timer.periodic(_recheckInterval, (_) => refresh());
    _showBlocker();
  }

  static void _showBlocker() {
    if (isOnline.value || isBlockerVisible || _pushScheduled) return;
    if (Get.key.currentState == null) {
      // App not built yet (called from main) → try after the first frame.
      _pushScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _pushScheduled = false;
        _showBlocker();
      });
      return;
    }
    // If the route is later removed while still offline (e.g. offAllNamed),
    // onRouteChanged and the recheck timer push it again.
    _pushScheduled = true;
    Get.toNamed(AppRoutes.noInternet);
    // Cleared once the screen mounts (isBlockerVisible takes over).
    WidgetsBinding.instance.addPostFrameCallback((_) => _pushScheduled = false);
  }
}
