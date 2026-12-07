import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:get/get.dart';
import 'package:mobile_device_identifier/mobile_device_identifier.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../constant/app_constant.dart';
import '../../data/models/guest_login_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_managers/splash_ad_waterfall.dart';
import '../../services/api_service.dart';
import '../../services/connectivity_service.dart';
import '../../services/consent_service.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
import '../../services/paywall_flow_service.dart';
import '../../services/revenue_cat_service.dart';
import '../../services/shortcut_service.dart';
import '../../utils/force_update_dialog.dart';
import '../../utils/pref_service.dart';
import '../home/home_controller.dart';

class SplashController extends GetxController {
  final RxDouble progress = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    _startInitFlow();
  }

  Future<void> _waitForFirstFrame() async {
    final completer = Completer<void>();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
  }

  Future<void> _startInitFlow() async {
    await PrefService.recordAppOpen();
    // Offline → the No Internet screen is shown; nothing loads until the
    // connection is back.
    await ConnectivityService.waitUntilOnline();
    progress.value = 0.2;
    await RemoteConfigService.init();
    await RemoteConfigService.fetchLatestConfig();
    // RevenueCat keys can be empty until you add them — safe no-op then.
    await RevenueCatService.init();
    progress.value = 0.4;

    // Dialog needs a mounted navigator overlay (first splash frame).
    await _waitForFirstFrame();

    // Remote Config `update_config` / platform update config:
    // force_update_required=true  → block until store update
    // false + newer min/latest    → same dialog with Later, then continue
    final canContinue = await ForceUpdateDialog.checkAndPrompt();
    if (!canContinue) {
      progress.value = 1.0;
      if (kDebugMode) {
        debugPrint('🛑 [Splash] Blocked by force update');
      }
      return;
    }

    // measure_tape order: consent first → Mobile Ads → then splash ads.
    progress.value = 0.55;
    if (kDebugMode) {
      debugPrint('🛡️ [Splash] GDPR/UMP gather before Mobile Ads / splash ads');
    }
    await ConsentService.handleGDPR();
    await ConsentService.initializeMobileAds();

    progress.value = 0.6;
    await _performGuestLogin();
    progress.value = 1.0;

    await SplashAdWaterfall.run(
      onComplete: () {
        // Waterfall does not await async callbacks — schedule explicitly.
        unawaited(_navigateAfterSplash());
      },
    );
  }

  Future<void> _navigateAfterSplash() async {
    // Hard gate again right before leaving splash (ads may have covered UI;
    // uninstall shortcut must still honor force update).
    final canContinue = await ForceUpdateDialog.checkAndPrompt(forceOnly: true);
    if (!canContinue) {
      if (kDebugMode) {
        debugPrint('🛑 [Splash] Blocked by force update before navigate');
      }
      return;
    }

    final isLanguageDone = PrefService.getBool(PrefService.isLanguageDone);
    final isIntroDone = PrefService.getBool(PrefService.isIntroDone);

    if (!isLanguageDone) {
      Get.offAllNamed(AppRoutes.language);
      return;
    }
    if (!isIntroDone) {
      Get.offAllNamed(AppRoutes.onboarding);
      return;
    }

    final shortcut = await ShortcutService.getInitialShortcut();
    if (kDebugMode) {
      debugPrint('➡️ [Splash] Navigate after splash, shortcut=$shortcut');
    }

    if (shortcut == 'uninstall_app') {
      Get.offAllNamed(AppRoutes.uninstallRetention);
      return;
    }

    // Shortcut destination applied when home is finally created (after paywall).
    if (shortcut == 'templates') {
      HomeLaunchIntent.set(tab: 1);
    } else if (shortcut == 'reminders') {
      HomeLaunchIntent.set(tab: 2);
    }

    // Reopen paywall from splash directly — no home flash underneath.
    final openedReopen = await PaywallFlowService.openOnReopenIfNeeded(
      replaceStack: true,
    );
    if (openedReopen) return;

    Get.offAllNamed(AppRoutes.home);
  }

  Future<String> _getRealDeviceId() async {
    String resolvedId = '';
    try {
      resolvedId = await MobileDeviceIdentifier().getDeviceId() ?? '';
    } catch (e) {
      if (kDebugMode) {
        debugPrint('MobileDeviceIdentifier error: $e');
      }
    }

    if (resolvedId.isNotEmpty) {
      await PrefService.setValue(PrefService.deviceId, resolvedId);
      return resolvedId;
    }
    return PrefService.getString(PrefService.deviceId);
  }

  Future<void> _performGuestLogin() async {
    final stopwatch = Stopwatch()..start();
    var realAppVersion = appVersion;
    var countryCode = 'US';

    void logFail(String reason, {int? statusCode, String? message}) {
      LogEventManager.logGuestLoginFail(
        reason: reason,
        durationMs: stopwatch.elapsedMilliseconds,
        countryCode: countryCode,
        appVersion: realAppVersion,
        statusCode: statusCode,
        errorMessage: message,
      );
    }

    try {
      final deviceId = await _getRealDeviceId();
      final packageInfo = await PackageInfo.fromPlatform();
      realAppVersion = packageInfo.version.isNotEmpty
          ? packageInfo.version
          : appVersion;
      final rawCountry = PlatformDispatcher.instance.locale.countryCode ?? '';
      countryCode = rawCountry.isNotEmpty ? rawCountry : 'US';

      String fcmToken = '';
      try {
        fcmToken = await FirebaseMessaging.instance.getToken() ?? '';
      } catch (_) {}

      final url = '${baseUrl}auth/guest-login';
      final response = await ApiService.post(
        url: url,
        requiresAuth: false,
        body: {
          'deviceId': deviceId,
          'platform': !kIsWeb && Platform.isIOS ? 'ios' : 'android',
          'appVersion': realAppVersion,
          'fcmToken': fcmToken,
          'adSource': 'organic',
          'countryCode': countryCode,
        },
      );

      if (response == null) {
        final failure = ApiService.lastFailure(url);
        logFail(failure?.reason ?? 'network', message: failure?.message);
        return;
      }
      if (response.statusCode != 200) {
        logFail(
          'http_${response.statusCode}',
          statusCode: response.statusCode,
          message: ApiService.lastFailure(url)?.message,
        );
        return;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final parsed = GuestLoginResponse.fromJson(decoded);
      if (!parsed.success) {
        logFail('api_error', statusCode: 200, message: parsed.message);
        return;
      }
      if (parsed.data == null || parsed.data!.token.isEmpty) {
        logFail('invalid_response', statusCode: 200);
        return;
      }

      await PrefService.setValue(PrefService.accessToken, parsed.data!.token);
      await PrefService.setValue(PrefService.userCredits, parsed.data!.credits);
      LogEventManager.logGuestLoginSuccess(
        credits: parsed.data!.credits,
        durationMs: stopwatch.elapsedMilliseconds,
        countryCode: countryCode,
        appVersion: realAppVersion,
      );
      if (kDebugMode) {
        debugPrint('Guest login success — credits: ${parsed.data!.credits}');
      }
    } catch (e) {
      // Bad JSON shape or a local error before / after the request.
      logFail(
        e is FormatException || e is TypeError
            ? 'invalid_response'
            : 'exception',
        message: e.runtimeType.toString(),
      );
      if (kDebugMode) {
        debugPrint('Guest login error: $e');
      }
    }
  }
}
