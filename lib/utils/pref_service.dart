import 'package:shared_preferences/shared_preferences.dart';
import '../services/remote_config_service.dart';

class PrefService {
  static SharedPreferences? _prefs;

  // Constants keys
  static const String accessToken = 'access_token';
  static const String userId = 'user_id';
  static const String refreshToken = 'refresh_token';
  static const String userCredits = 'user_credits';
  static const String hasSeenTipsSheet = 'has_seen_tips_sheet';
  static const String hasSeenTemplateHoldGuide = 'has_seen_template_hold_guide';
  static const String hasAskedNotification = 'has_asked_notification';
  static const String lastExactAlarmAskMs = 'last_exact_alarm_ask_ms';
  static const String savedReminders = 'saved_reminders_v1';
  static const String selectedLanguageCode = 'selected_language_code';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String userName = 'user_name';
  static const String isAppLock = 'is_app_lock';
  static const String deviceId = 'device_id';
  static const String isDeviceInfoLogged = 'is_device_info_logged';
  static const String isFirstTime = 'is_first_time';
  static const String isSubscribed = 'is_subscribed';

  // Attribution & Marketing
  static const String isIntroDone = 'is_intro_done';
  static const String isLanguageDone = 'is_language_done';
  static const String isMarketingUser = 'is_marketing_user';
  static const String userAttributionType = 'user_attribution_type';
  static const String isPremium = 'is_premium';
  static const String appOpenCount = 'app_open_count';

  /// Interstitials shown today (interstitial_daily_cap) + the day they count.
  static const String interDailyCount = 'inter_daily_count';
  static const String interDailyDate = 'inter_daily_date';

  // Rate Us prompts
  static const String rateUsSaveCount = 'rate_us_save_count';

  /// Finished generations whose result was shown (Rate Us trigger) and
  /// the last job ids already counted (each job counts once).
  static const String rateUsGenerationCount = 'rate_us_generation_count';
  static const String rateUsCountedJobIds = 'rate_us_counted_job_ids';
  static const String rateUsHasHighRated = 'rate_us_has_high_rated';
  static const String rateUsHasLowRated = 'rate_us_has_low_rated';

  // Background generation job polling
  static const String pendingGenerationJobId = 'pending_generation_job_id';
  static const String pendingGenerationIsVideo = 'pending_generation_is_video';
  static const String pendingGenerationIsCard = 'pending_generation_is_card';
  static const String pendingGenerationImagePath =
      'pending_generation_image_path';
  static const String pendingGenerationEndpoint = 'pending_generation_endpoint';
  static const String pendingGenerationKind = 'pending_generation_kind';
  static const String lastGenerationStatus = 'last_generation_status';
  static const String lastGenerationResultUrl = 'last_generation_result_url';
  static const String lastGenerationJobId = 'last_generation_job_id';

  // Initialize SharedPreferences
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Call once per process start after [init].
  static Future<void> recordAppOpen() async {
    if (!containsKey(appOpenCount)) {
      final existingUser = getBool(isIntroDone, defaultValue: false);
      await setValue(appOpenCount, existingUser ? 999 : 1);
      return;
    }
    await setValue(appOpenCount, getInt(appOpenCount) + 1);
  }

  /// True when the user's cold-start count is within the dynamic Remote Config threshold.
  static bool get isFirstTimeAdUser {
    final limit = RemoteConfigService.firstTimeUserOpenCount;
    return getInt(appOpenCount, defaultValue: 1) <= limit;
  }

  static bool containsKey(String key) {
    return _prefs?.containsKey(key) ?? false;
  }

  // Getters
  static String getString(String key, {String defaultValue = ''}) {
    return _prefs?.getString(key) ?? defaultValue;
  }

  static bool getBool(String key, {bool defaultValue = false}) {
    return _prefs?.getBool(key) ?? defaultValue;
  }

  static int getInt(String key, {int defaultValue = 0}) {
    return _prefs?.getInt(key) ?? defaultValue;
  }

  static double getDouble(String key, {double defaultValue = 0.0}) {
    return _prefs?.getDouble(key) ?? defaultValue;
  }

  static List<String> getStringList(String key) {
    return _prefs?.getStringList(key) ?? const [];
  }

  // Setters
  static Future<bool> setValue(String key, dynamic value) async {
    if (_prefs == null) return false;
    if (value is String) {
      return await _prefs!.setString(key, value);
    } else if (value is bool) {
      return await _prefs!.setBool(key, value);
    } else if (value is int) {
      return await _prefs!.setInt(key, value);
    } else if (value is double) {
      return await _prefs!.setDouble(key, value);
    } else if (value is List<String>) {
      return await _prefs!.setStringList(key, value);
    }
    return false;
  }

  // Clear specific key
  static Future<bool> remove(String key) async {
    return await _prefs?.remove(key) ?? false;
  }

  // Clear all preferences
  static Future<bool> clear() async {
    return await _prefs?.clear() ?? false;
  }
}
