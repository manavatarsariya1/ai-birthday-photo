import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/ad_service/ad_services.dart';

const String appFontFamily = 'Poppins';

// App Environment Constants
String appName = 'AI Birthday';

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

// API Base URLs
String baseUrlLive = 'https://api.yourapp.com/';
String baseUrlDev = 'http://192.168.0.61:7040/api/v1/';
bool isLiveMode = false;

String get baseUrl => isLiveMode ? baseUrlLive : baseUrlDev;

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

  /// RevenueCat public SDK keys — fill later (leave empty until ready).
  /// Android: Google Play app public API key from RevenueCat dashboard.
  /// iOS: App Store app public API key from RevenueCat dashboard.
  static const String revenueCatAndroidApiKey = '';
  static const String revenueCatIosApiKey = '';
}

const String appShareLink =
    'https://play.google.com/store/apps/details?id=birthday.master.studio.birthdaycake';
const String appShareMessage =
    'Check out AI Birthday Photo & Video! Create stunning birthday photos, videos & cards:\n$appShareLink';

/// Text sent with EVERY share (share sheet, WhatsApp, Facebook, Instagram):
/// [message] — or the default "Check out my creation…" line — plus the live
/// app link. Change [appShareLink] above and every share picks it up.
String shareTextWithLink([String? message]) {
  final base = (message == null || message.trim().isEmpty)
      ? 'shareCreationText'.tr
      : message.trim();
  return base.contains(appShareLink) ? base : '$base\n\n$appShareLink';
}

const String privacyPolicyUrl =
    'https://birthday-photo-video-maker.blogspot.com/2026/12/privacy-policy.html';
const String termsAndConditionsUrl =
    'https://birthday-photo-video-maker.blogspot.com/2026/12/terms-and-conditions.html';

Future<void> openExternalUrl(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  ADService.suppressBackgroundOpenAdFor();
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
