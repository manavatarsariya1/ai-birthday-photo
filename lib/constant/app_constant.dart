import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/ad_service/ad_services.dart';
import '../utils/pref_service.dart';
import '../utils/share_texts.dart';

const String appFontFamily = 'Poppins';

// App Environment Constants
const String appName = 'Birthday Photo & Video Maker';

/// App version, e.g. "1.0.1". Filled from the installed app by
/// [loadAppVersion] at start-up, so it always matches `version:` in
/// pubspec.yaml (the part before "+"). Used for the `x-app-version` API
/// header, guest login, Settings, etc. "1.0.0" is only a fallback.
String appVersion = '1.0.0';
String dynamicAppVersion = '1.0.0';

/// Reads the real version once (cheap after that). Call before the first
/// API request — in `main()` and in background isolates.
Future<void> loadAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isNotEmpty) {
      appVersion = info.version;
      dynamicAppVersion = info.version;
    }
  } catch (_) {}
}

String _currentAppVersion() => appVersion;

// ── API Base URLs ─────────────────────────────────────────────────────────
// Live URL: Remote Config `server_url_config` (global key) can override it:
//   {"android_base_url_live": "https://.../api/v1/"}
// (iOS reads "ios_base_url_live" when added). Dev URL: always this file.
const String defaultBaseUrlLive = 'https://aibirthday.androoceans.com/api/v1/';
const String baseUrlDev = 'http://192.168.0.61:3005/api/v1/';

String baseUrlLive = defaultBaseUrlLive;

/// Which backend the app talks to: true = live (URL from Remote Config
/// `server_url_config`), false = [baseUrlDev]. Set here only, never from
/// Remote Config. Has nothing to do with ads (those follow `show_ads` and
/// each placement's own flag).
bool isLiveMode = false;

/// Release builds block screenshots / screen recording when true (debug
/// always allows them). Also change BLOCK_SCREENSHOTS in
/// android/.../MainActivity.kt.
const bool blockScreenshotsInRelease = true;

String get baseUrl => isLiveMode ? baseUrlLive : baseUrlDev;

const String _prefServerUrlLive = 'server_base_url_live';

/// Key inside `server_url_config` for this platform's live URL.
String get _liveUrlKey =>
    Platform.isIOS ? 'ios_base_url_live' : 'android_base_url_live';

/// A usable base URL ("http(s)://host/...", always ending in "/"), or null.
String? _cleanBaseUrl(Object? value) {
  final raw = value?.toString().trim() ?? '';
  if (raw.isEmpty) return null;
  final uri = Uri.tryParse(raw);
  if (uri == null ||
      !(uri.scheme == 'https' || uri.scheme == 'http') ||
      uri.host.isEmpty) {
    return null;
  }
  return raw.endsWith('/') ? raw : '$raw/';
}

/// Applies `server_url_config` from Remote Config (live URL only). A bad /
/// missing value keeps the built-in live URL. The result is saved so the
/// next cold start (before Remote Config loads) and background isolates use
/// the same server.
Future<void> applyServerUrlConfig(String json) async {
  try {
    final map = jsonDecode(json);
    if (map is! Map) return;
    baseUrlLive = _cleanBaseUrl(map[_liveUrlKey]) ?? defaultBaseUrlLive;
    await PrefService.setValue(_prefServerUrlLive, baseUrlLive);
    if (kDebugMode) debugPrint('🌐 [ServerUrl] baseUrl = $baseUrl');
  } catch (_) {}
}

/// Uses the last live URL from Remote Config, if any. Call after
/// [PrefService.init] — at start-up and in background isolates.
void loadSavedServerUrls() {
  try {
    final live = _cleanBaseUrl(PrefService.getString(_prefServerUrlLive));
    if (live != null) baseUrlLive = live;
  } catch (_) {}
}

// Navigation Transition
const Transition appDefaultTransition = Transition.noTransition;

/// Standard static constants class
class AppConstant {
  AppConstant._();

  static const String appName = 'Flutter Master Boilerplate';

  /// Same as the top-level [appVersion] (real version from pubspec).
  static String get appVersion => _currentAppVersion();
  static const String playStoreUrl = appShareLink;
  static const String appStoreUrl = 'https://apps.apple.com/app/id0000000000';

  /// RevenueCat public SDK keys (dashboard → API keys).
  /// Android: Google Play app public API key.
  /// iOS: App Store app public API key (empty until the iOS app is added).
  static const String revenueCatAndroidApiKey =
      'goog_NjmqGmSxHsETPqiCQSxwdgLYTix';
  static const String revenueCatIosApiKey = '';
}

// ── Store listing (live app) ───────────────────────────────────────────────
// Every Play Store redirect in the app (rate, update, share) uses these.
// Debug builds run under the dev package, but the store link always points
// to the live listing.
const String livePackageName = 'birthday.master.studio.birthdaycake';

/// Web link — for sharing and as the browser fallback.
const String playStoreWebUrl =
    'https://play.google.com/store/apps/details?id=$livePackageName';

/// Opens the Play Store app straight on the listing.
const String playStoreMarketUrl = 'market://details?id=$livePackageName';

const String appShareLink = playStoreWebUrl;

/// Text sent with EVERY share (share sheet, WhatsApp, Facebook, Instagram):
/// [message] (the feature's English text, see ShareTexts) — or the general
/// app line — plus the live app link. Change [appShareLink] above and every
/// share picks it up.
String shareTextWithLink([String? message]) {
  final base = (message == null || message.trim().isEmpty)
      ? ShareTexts.app
      : message.trim();
  return base.contains(appShareLink) ? base : '$base\n\n$appShareLink';
}

const String privacyPolicyUrl =
    'https://birthday-photo-video-maker.blogspot.com/2026/12/privacy-policy.html';
const String termsAndConditionsUrl =
    'https://birthday-photo-video-maker.blogspot.com/2026/12/terms-and-conditions.html';

/// Opens the app's store listing: Play Store app on Android (browser if the
/// Play Store app is missing), App Store on iOS.
///
/// [url] — optional link from Remote Config (e.g. `update_url`). A Play
/// Store web link for this app is still opened in the Play Store app; any
/// other link is opened as given.
Future<bool> openStoreListing({String? url}) async {
  ADService.suppressBackgroundOpenAdFor();
  final custom = url?.trim() ?? '';
  try {
    if (Platform.isIOS) {
      final target = custom.isNotEmpty ? custom : AppConstant.appStoreUrl;
      final uri = Uri.tryParse(target);
      if (uri == null) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    final isOwnListing =
        custom.isEmpty ||
        (custom.contains('play.google.com') &&
            custom.contains(livePackageName));
    if (!isOwnListing) {
      final uri = Uri.tryParse(custom);
      if (uri == null) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    // Play Store app first.
    try {
      final opened = await launchUrl(
        Uri.parse(playStoreMarketUrl),
        mode: LaunchMode.externalNonBrowserApplication,
      );
      if (opened) return true;
    } catch (_) {
      // No Play Store app → browser below.
    }
    return await launchUrl(
      Uri.parse(playStoreWebUrl),
      mode: LaunchMode.externalApplication,
    );
  } catch (e) {
    if (kDebugMode) debugPrint('[Store] open listing failed: $e');
    return false;
  }
}

Future<void> openExternalUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  ADService.suppressBackgroundOpenAdFor();
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
