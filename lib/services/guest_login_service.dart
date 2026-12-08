import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:mobile_device_identifier/mobile_device_identifier.dart';

import '../constant/app_constant.dart';
import '../data/models/guest_login_model.dart';
import 'revenue_cat_service.dart';
import '../utils/pref_service.dart';
import 'api_service.dart';
import 'log_event_manager.dart';
import 'remote_config_service.dart';

/// Single place for `POST auth/guest-login`, used by the splash flow and by
/// the home fallback (when no token is saved). Both send the same body:
///   deviceId    — real device ID from mobile_device_identifier (saved in prefs)
///   platform    — ios / android
///   appVersion  — installed app version
///   fcmToken    — Firebase Messaging token ('' if unavailable)
///   adSource    — install attribution: organic / meta / marketing
///   countryCode — device locale region ('US' fallback)
class GuestLoginService {
  GuestLoginService._();

  /// Logs in as guest, saves the token + credits, and returns the data on
  /// success (null on any failure; the fail event is logged).
  static Future<GuestLoginData?> login() async {
    final stopwatch = Stopwatch()..start();
    var countryCode = 'US';

    void logFail(String reason, {int? statusCode, String? message}) {
      LogEventManager.logGuestLoginFail(
        reason: reason,
        durationMs: stopwatch.elapsedMilliseconds,
        countryCode: countryCode,
        appVersion: appVersion,
        statusCode: statusCode,
        errorMessage: message,
      );
    }

    try {
      await loadAppVersion();
      final deviceId = await resolveDeviceId();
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
          'appVersion': appVersion,
          'fcmToken': fcmToken,
          'adSource': RemoteConfigService.getAttributionType(),
          'countryCode': countryCode,
        },
      );

      if (response == null) {
        final failure = ApiService.lastFailure(url);
        logFail(failure?.reason ?? 'network', message: failure?.message);
        return null;
      }
      if (response.statusCode != 200 && response.statusCode != 201) {
        logFail(
          'http_${response.statusCode}',
          statusCode: response.statusCode,
          message: ApiService.lastFailure(url)?.message,
        );
        return null;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final parsed = GuestLoginResponse.fromJson(decoded);
      if (!parsed.success) {
        logFail(
          'api_error',
          statusCode: response.statusCode,
          message: parsed.message,
        );
        return null;
      }
      final data = parsed.data;
      if (data == null || data.token.isEmpty) {
        logFail('invalid_response', statusCode: response.statusCode);
        return null;
      }

      await PrefService.setValue(PrefService.accessToken, data.token);
      await PrefService.setValue(PrefService.userCredits, data.credits);
      // Same user in RevenueCat as in our backend (purchases / premium).
      if (data.userId.isNotEmpty) {
        await RevenueCatService.logInUser(data.userId);
      }
      LogEventManager.logGuestLoginSuccess(
        credits: data.credits,
        durationMs: stopwatch.elapsedMilliseconds,
        countryCode: countryCode,
        appVersion: appVersion,
      );
      if (kDebugMode) {
        debugPrint(
          'Guest login success — credits: ${data.credits}, '
          'deviceId: $deviceId, adSource: ${RemoteConfigService.getAttributionType()}',
        );
      }
      return data;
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
      return null;
    }
  }

  /// Real device ID from mobile_device_identifier (tried twice), saved in
  /// prefs so the same ID is sent even if the plugin fails later.
  static Future<String> resolveDeviceId() async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final id = (await MobileDeviceIdentifier().getDeviceId() ?? '').trim();
        if (id.isNotEmpty) {
          if (PrefService.getString(PrefService.deviceId) != id) {
            await PrefService.setValue(PrefService.deviceId, id);
          }
          return id;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint(
            'MobileDeviceIdentifier error (attempt ${attempt + 1}): $e',
          );
        }
      }
    }
    return PrefService.getString(PrefService.deviceId);
  }
}
