import 'package:get/get.dart';

const String appFontFamily = 'Poppins';

// App Environment Constants
String appName = 'AI Birthday';
String appVersion = '1.0.0';
String dynamicAppVersion = '1.0.0';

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
  static const String appVersion = '1.0.0';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.example.flutter_getx_project_structure';
  static const String appStoreUrl = 'https://apps.apple.com/app/id0000000000';

  /// RevenueCat public SDK keys — fill later (leave empty until ready).
  /// Android: Google Play app public API key from RevenueCat dashboard.
  /// iOS: App Store app public API key from RevenueCat dashboard.
  static const String revenueCatAndroidApiKey = '';
  static const String revenueCatIosApiKey = '';
}

const String appShareLink =
    'https://play.google.com/store/apps/details?id=com.aibirthdayphoto.ai_birthday_photo';
const String appShareMessage =
    'Check out AI Birthday Photo & Video! Create stunning birthday photos, videos & cards:\n$appShareLink';
