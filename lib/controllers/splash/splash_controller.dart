import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:mobile_device_identifier/mobile_device_identifier.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../constant/app_constant.dart';
import '../../data/models/guest_login_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_managers/splash_ad_waterfall.dart';
import '../../services/api_service.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
import '../../services/shortcut_service.dart';
import '../../utils/force_update_dialog.dart';
import '../../utils/pref_service.dart';
import '../home/home_controller.dart';

class SplashController extends GetxController {
  final RxDouble progress = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    LogEventManager.logSplashView();
    _startInitFlow();
  }

  Future<void> _startInitFlow() async {
    progress.value = 0.2;
    await RemoteConfigService.init();
    await RemoteConfigService.fetchLatestConfig();
    progress.value = 0.4;

    // Remote Config `update_config`:
    // force_update_required=true  → block until store update
    // false + newer min version   → same dialog with Later, then continue
    final updateInfo = await RemoteConfigService.checkAppUpdate();
    if (updateInfo.isForceUpdate) {
      progress.value = 1.0;
      await ForceUpdateDialog.show(info: updateInfo);
      return;
    }
    if (updateInfo.isSoftUpdate) {
      await ForceUpdateDialog.show(info: updateInfo);
    }

    progress.value = 0.6;
    await _performGuestLogin();
    progress.value = 1.0;

    await SplashAdWaterfall.run(
      onComplete: () async {
        final isLanguageDone = PrefService.getBool(PrefService.isLanguageDone);
        final isIntroDone = PrefService.getBool(PrefService.isIntroDone);

        if (!isLanguageDone) {
          Get.offAllNamed(AppRoutes.language);
        } else if (!isIntroDone) {
          Get.offAllNamed(AppRoutes.onboarding);
        } else {
          final shortcut = await ShortcutService.getInitialShortcut();
          if (shortcut == 'uninstall_app') {
            Get.offAllNamed(AppRoutes.uninstallRetention);
          } else {
            Get.offAllNamed(AppRoutes.home);
            if (shortcut == 'templates' && Get.isRegistered<HomeController>()) {
              Get.find<HomeController>().selectedTabIndex.value = 1;
            } else if (shortcut == 'reminders' &&
                Get.isRegistered<HomeController>()) {
              Get.find<HomeController>().selectedTabIndex.value = 2;
            }
          }
        }
      },
    );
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
    try {
      final deviceId = await _getRealDeviceId();
      final packageInfo = await PackageInfo.fromPlatform();
      final realAppVersion =
          packageInfo.version.isNotEmpty ? packageInfo.version : appVersion;
      final rawCountry = PlatformDispatcher.instance.locale.countryCode ?? '';
      final countryCode = rawCountry.isNotEmpty ? rawCountry : 'US';

      String fcmToken = '';
      try {
        fcmToken = await FirebaseMessaging.instance.getToken() ?? '';
      } catch (_) {}

      final response = await ApiService.post(
        url: '${baseUrl}auth/guest-login',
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

      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final parsed = GuestLoginResponse.fromJson(decoded);
        if (parsed.success && parsed.data != null) {
          await PrefService.setValue(
            PrefService.accessToken,
            parsed.data!.token,
          );
          await PrefService.setValue(
            PrefService.userCredits,
            parsed.data!.credits,
          );
          if (kDebugMode) {
            debugPrint(
              'Guest login success — credits: ${parsed.data!.credits}',
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Guest login error: $e');
      }
    }
  }
}
