import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../constant/app_constant.dart';
import '../data/models/app_update_model.dart';
import '../data/models/default_offer_dialog_config.dart';
import '../data/models/default_paywall_config.dart';
import '../data/models/default_paywall_flow.dart';
import '../data/models/default_rate_us_config.dart';
import '../data/models/firebase_ad_config_model.dart';
import '../data/models/offer_dialog_config_model.dart';
import '../data/models/paywall_config_model.dart';
import '../data/models/paywall_flow_model.dart';
import '../data/models/rate_us_config_model.dart';
import '../utils/pref_service.dart';
import 'ad_service/ad_label_key.dart';
import 'ad_service/ad_services.dart';
import 'ad_service/ad_managers/ad_manager_app_open.dart';
import 'ad_service/ad_managers/revenue_threshold_manager.dart';

class RemoteConfigService {
  RemoteConfigService._();
  static final RemoteConfigService instance = RemoteConfigService._();

  static final FirebaseRemoteConfig _remoteConfig =
      FirebaseRemoteConfig.instance;

  static FirebaseRemoteConfig get remoteConfig => _remoteConfig;

  static const MethodChannel _referrerChannel = MethodChannel(
    'flutter_getx_project_structure/referrer',
  );

  /// Debug builds read the `test_ads` key first (see _resolveRemoteConfigJson).
  static const bool isTestMode = kDebugMode;
  static int _appBuildNumber = 1;

  // ── Remote Config Keys ─────────────────────────────────────────────────────
  // App Update — primary key (shared). Platform keys kept as fallback.
  static const String keyUpdateConfig = 'update_config';
  static const String keyAndroidUpdateConfig = 'android_update_config';
  static const String keyIosUpdateConfig = 'ios_update_config';

  // Paywall1 — attribution-based Remote Config keys
  static const String keyOrganicPaywallConfig = 'organic_paywall_config_v1_0_1';
  static const String keyMetaPaywallConfig = 'meta_paywall_config_v1_0_1';
  static const String keyMarketingPaywallConfig =
      'marketing_paywall_config_v1_0_1';

  // Coin paywall (subscribed users buy coins) — attribution-based keys
  static const String keyOrganicCoinPaywallConfig =
      'organic_coin_paywall_config_v1_0_1';
  static const String keyMetaCoinPaywallConfig =
      'meta_coin_paywall_config_v1_0_1';
  static const String keyMarketingCoinPaywallConfig =
      'marketing_coin_paywall_config_v1_0_1';

  // Paywall flow — when/how paywall opens + close behavior
  static const String keyOrganicPaywallFlow = 'organic_paywall_flow_v1_0_1';
  static const String keyMetaPaywallFlow = 'meta_paywall_flow_v1_0_1';
  static const String keyMarketingPaywallFlow = 'marketing_paywall_flow_v1_0_1';

  // Special offer dialog — attribution-based root RC keys
  static const String keyOrganicOfferDialogConfig =
      'organic_offer_dialog_config_v1_0_1';
  static const String keyMetaOfferDialogConfig =
      'meta_offer_dialog_config_v1_0_1';
  static const String keyMarketingOfferDialogConfig =
      'marketing_offer_dialog_config_v1_0_1';

  // Core Ads Engine Keys
  static const String keyShowAds = 'show_ads';

  /// Boolean. true → Settings shows the "Test Login" row. Default false.
  static const String keyShowTestLogin = 'show_test_login';

  /// Global (not per attribution): backend base URLs, e.g.
  /// {"android_base_url_live": "https://.../api/v1/"}. Live URL only; the
  /// dev URL always comes from app_constant.
  /// isLiveMode (app_constant) picks which one is used.
  static const String keyServerUrlConfig = 'server_url_config';
  static const String keyFirstTimeUserOpenCount = 'first_time_user_open_count';
  static const String keyInterstitialGap = 'interstitial_gap';
  static const String keyInterTimerSecond = 'inter_timer_second';
  static const String keyOrganicLiveAds = 'organic_live_ads_v1_0_11';
  static const String keyMarketingLiveAds = 'marketing_live_ads_v1_0_11';
  static const String keyMetaMarketingLiveAds =
      'meta_marketing_live_ads_v1_0_11';
  static const String keyLiveAds = 'live_ads_v1';
  static const String keyFirebaseAdConfig = 'firebase_ad_config';
  static const String keyTestAds = 'test_ads';
  static const String keyRepeatableLifetimeRevenueValues =
      'repeatable_lifetime_revenue_values';

  /// Rate Us prompt rules (root RC key).
  static const String keyRateUsConfig = 'rate_us_config';

  // ── Default In-App Ads Fallbacks (LIVE AdMob unit IDs) ─────────────────────
  // Used only when Remote Config has no ads key (e.g. first launch offline).
  // Same IDs as the live Remote Config (organic / marketing / meta).
  static const String defaultFirebaseAdConfigJson =
      fallbackFirebaseAdConfigJson;

  static const String fallbackFirebaseAdConfigJson = '''
{
  "show_ads": true,
  "first_time_user_open_count": 2,
  "interstitial_min_gap_seconds": 30,
  "user_click_counter": 5,
  "is_inter_timer": false,
  "inter_timer_second": 30,
  "native_auto_refresh": true,
  "native_refresh_interval_sec": 30,
  "click_after_refresh_enable": true,
  "splash_inter_list": [
    "ca-app-pub-5930682041000484/8734206727",
    "ca-app-pub-5930682041000484/5558872331",
    "ca-app-pub-5930682041000484/1619627321"
  ],
  "splash_inter_timeouts_sec": [
    10
  ],
  "splash_open_app_ad_list": [
    "ca-app-pub-5930682041000484/3661436923"
  ],
  "splash_native_ad_list": [
    "ca-app-pub-5930682041000484/8063716364"
  ],
  "open_app_ad_list": [
    "ca-app-pub-5930682041000484/3661436923"
  ],
  "language_native_list": [
    "ca-app-pub-5930682041000484/4267941586"
  ],
  "onboarding_native_list": [
    "ca-app-pub-5930682041000484/3794840854"
  ],
  "inter_ad_list": [
    "ca-app-pub-5930682041000484/6149842771"
  ],
  "native_ad_list": [
    "ca-app-pub-5930682041000484/8063716364"
  ],
  "banner_ad_list": [
    "ca-app-pub-5930682041000484/7409110243"
  ],
  "rewarded_ad_list": [
    "ca-app-pub-5930682041000484/2042775484"
  ],
  "ads_data": {
    "background_open_app": {
      "ads_name": "background_open_app",
      "ads_type": "app_open",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "splash_open_app": {
      "adsName": "splash_open_app",
      "adsType": "interstitial",
      "enable_ads_first_time": true,
      "enable_ads_returning": true,
      "fallbacks": [
        {
          "enable": true,
          "enable_first_time": true,
          "enable_returning": true,
          "ads_type": "app_open",
          "priority": 1
        },
        {
          "enable": true,
          "enable_first_time": true,
          "enable_returning": true,
          "ads_type": "native",
          "priority": 2
        }
      ]
    },
    "splash_native": {
      "ads_name": "splash_native",
      "ads_type": "native",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "language_screen": {
      "ads_name": "language_screen",
      "ads_type": "native_large",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "onboarding_screen": {
      "ads_name": "onboarding_screen",
      "ads_type": "native",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "home_section_native": {
      "ads_name": "home_section_native",
      "ads_type": "native",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "home_banner": {
      "ads_name": "home_banner",
      "ads_type": "banner",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "exit_app_bottom_sheet": {
      "ads_name": "exit_app_bottom_sheet",
      "ads_type": "native",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "common_paywall_close": {
      "ads_name": "common_paywall_close",
      "ads_type": "interstitial",
      "enable_ads_first_time": true,
      "enable_ads_returning": true
    },
    "remove_watermark": {
      "adsName": "remove_watermark",
      "adsType": "rewarded",
      "enable_ads_first_time": true,
      "enable_ads_returning": true,
      "show_unlock_dialog": true
    }
  }
}
''';

  static const String fallbackMetaAdConfigJson = '''
{
  "show_ads": false,
  "first_time_user_open_count": 2,
  "interstitial_min_gap_seconds": 30,
  "user_click_counter": 5,
  "is_inter_timer": false,
  "inter_timer_second": 30,
  "native_auto_refresh": false,
  "native_refresh_interval_sec": 30,
  "click_after_refresh_enable": false,
  "splash_inter_list": [
    "ca-app-pub-5930682041000484/8734206727",
    "ca-app-pub-5930682041000484/5558872331",
    "ca-app-pub-5930682041000484/1619627321"
  ],
  "splash_inter_timeouts_sec": [
    10
  ],
  "splash_open_app_ad_list": [
    "ca-app-pub-5930682041000484/3661436923"
  ],
  "splash_native_ad_list": [
    "ca-app-pub-5930682041000484/8063716364"
  ],
  "open_app_ad_list": [
    "ca-app-pub-5930682041000484/3661436923"
  ],
  "language_native_list": [
    "ca-app-pub-5930682041000484/4267941586"
  ],
  "onboarding_native_list": [
    "ca-app-pub-5930682041000484/3794840854"
  ],
  "inter_ad_list": [
    "ca-app-pub-5930682041000484/6149842771"
  ],
  "native_ad_list": [
    "ca-app-pub-5930682041000484/8063716364"
  ],
  "banner_ad_list": [
    "ca-app-pub-5930682041000484/7409110243"
  ],
  "rewarded_ad_list": [
    "ca-app-pub-5930682041000484/2042775484"
  ],
  "ads_data": {
    "background_open_app": {
      "ads_name": "background_open_app",
      "ads_type": "app_open",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "splash_open_app": {
      "adsName": "splash_open_app",
      "adsType": "interstitial",
      "enable_ads_first_time": false,
      "enable_ads_returning": false,
      "fallbacks": []
    },
    "splash_native": {
      "ads_name": "splash_native",
      "ads_type": "native",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "language_screen": {
      "ads_name": "language_screen",
      "ads_type": "native_large",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "onboarding_screen": {
      "ads_name": "onboarding_screen",
      "ads_type": "native",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "home_section_native": {
      "ads_name": "home_section_native",
      "ads_type": "native",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "home_banner": {
      "ads_name": "home_banner",
      "ads_type": "banner",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "exit_app_bottom_sheet": {
      "ads_name": "exit_app_bottom_sheet",
      "ads_type": "native",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "common_paywall_close": {
      "ads_name": "common_paywall_close",
      "ads_type": "interstitial",
      "enable_ads_first_time": false,
      "enable_ads_returning": false
    },
    "remove_watermark": {
      "adsName": "remove_watermark",
      "adsType": "rewarded",
      "enable_ads_first_time": false,
      "enable_ads_returning": false,
      "show_unlock_dialog": true
    }
  }
}
''';

  // In-app default configs
  static final Map<String, dynamic> _defaults = {
    keyUpdateConfig: jsonEncode({
      'force_update_required': false,
      'min_app_version': '1.0.0',
    }),
    keyAndroidUpdateConfig: jsonEncode({
      'min_version': '1.0.0',
      'latest_version': '1.0.0',
      'is_force_update': false,
      'is_soft_update': false,
      'update_url': appShareLink,
      'title': '',
      'message': '',
    }),
    keyIosUpdateConfig: jsonEncode({
      'min_version': '1.0.0',
      'latest_version': '1.0.0',
      'is_force_update': false,
      'is_soft_update': false,
      'update_url': AppConstant.appStoreUrl,
      'title': '',
      'message': '',
    }),
    keyShowAds: false,
    keyShowTestLogin: false,
    keyServerUrlConfig: jsonEncode({
      'android_base_url_live': defaultBaseUrlLive,
    }),
    keyFirstTimeUserOpenCount: 1,
    keyInterstitialGap: 15,
    keyInterTimerSecond: 15,
    'user_scenario': 'auto',
    keyOrganicLiveAds: defaultFirebaseAdConfigJson,
    keyMarketingLiveAds: defaultFirebaseAdConfigJson,
    keyMetaMarketingLiveAds: fallbackMetaAdConfigJson,
    keyLiveAds: defaultFirebaseAdConfigJson,
    keyTestAds: defaultFirebaseAdConfigJson,
    keyFirebaseAdConfig: defaultFirebaseAdConfigJson,
    keyRepeatableLifetimeRevenueValues: '0.11',
    'list_language': 'en, hi, es, fr, de, ar, ru, ko, vi, fil',
    'language_screen_config':
        '{"confirm_button_type":"done_button","always_show_confirm_button":true,"auto_select_default":false,"default_language_code":"en","confirm_button_hand_animation":true,"language_item_hand_animation":true}',
    // Paywall + offer dialog content: read from Remote Config first. When RC
    // has no value, getPaywallConfig / getOfferDialogConfig use the in-app
    // English fallback (default_paywall_config.dart /
    // default_offer_dialog_config.dart). Prices are never defaulted.
    keyOrganicPaywallFlow: defaultPaywallFlowJson,
    keyMetaPaywallFlow: defaultPaywallFlowJson,
    keyMarketingPaywallFlow: defaultPaywallFlowJson,
    keyRateUsConfig: defaultRateUsConfigJson,
  };

  // ── Initialization ─────────────────────────────────────────────────────────
  static Future<void>? _referrerFuture;
  static Future<void>? _setupFuture;

  static Future<void> init() async {
    try {
      _referrerFuture ??= _resolveInstallReferrer();
      _setupFuture ??= _applySettingsAndDefaults();
      await _setupFuture;
      // Values activated on an earlier launch are available right away.
      await _applyServerUrl();

      AdManagerAppOpen.instance.init();
      ADService.bindPremiumListener();
      await RevenueThresholdManager.init();

      if (kDebugMode) {
        debugPrint('✅ [RemoteConfigService] Initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [RemoteConfigService] Init error: $e');
      }
    }
  }

  /// Backend base URLs from `server_url_config` (global key). Invalid or
  /// missing values keep the built-in URLs (app_constant).
  static Future<void> _applyServerUrl() async {
    try {
      final raw = _remoteConfig.getString(keyServerUrlConfig).trim();
      if (raw.isNotEmpty) await applyServerUrlConfig(raw);
    } catch (_) {}
  }

  static Future<void> _applySettingsAndDefaults() async {
    try {
      await _remoteConfig.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 5),
          minimumFetchInterval: Duration.zero,
        ),
      );
      await _remoteConfig.setDefaults(_defaults);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [RemoteConfigService] setDefaults error: $e');
      }
    }
  }

  /// Resolves Organic vs Marketing (Meta / Other) attribution (Android only).
  /// True while the Play Install Referrer has not answered (slow device /
  /// timeout / error) and no attribution is saved yet. Until the real answer
  /// arrives, the user is treated as "marketing" (never organic) for this
  /// session. Nothing is saved for this guess.
  static bool _referrerUnresolved = false;

  static Future<void> _saveAttribution(String attributionType) async {
    await PrefService.setValue(
      PrefService.userAttributionType,
      attributionType,
    );
    await PrefService.setValue(
      PrefService.isMarketingUser,
      attributionType != 'organic',
    );
    _referrerUnresolved = false;
    _invalidateAdConfigCache();
    _invalidatePaywallConfigCache();
  }

  static Future<void> _resolveInstallReferrer() async {
    if (!GetPlatform.isAndroid) return;
    final call = _referrerChannel.invokeMethod<String>('checkAttributionType');
    try {
      final String? attributionType = await call.timeout(
        const Duration(seconds: 3),
      );
      if (attributionType != null && attributionType.isNotEmpty) {
        await _saveAttribution(attributionType);
      }
      if (kDebugMode) {
        debugPrint(
          '📱 [InstallReferrer] Android attribution: $attributionType',
        );
      }
    } catch (e) {
      // No answer in time (slow device) or the check failed. If nothing is
      // saved from an earlier launch, use marketing until the real answer
      // arrives — never guess organic.
      _referrerUnresolved = !_hasSavedAttribution();
      if (kDebugMode) {
        debugPrint(
          '⚠️ [InstallReferrer] Referrer check failed/timed out: $e '
          '(unresolved → ${_referrerUnresolved ? 'marketing' : 'saved value'})',
        );
      }
      if (_referrerUnresolved) {
        // The native check keeps running; save its answer when it lands.
        unawaited(
          call
              .then<void>((late) async {
                if (late != null && late.isNotEmpty) {
                  await _saveAttribution(late);
                  if (kDebugMode) {
                    debugPrint('📱 [InstallReferrer] Late attribution: $late');
                  }
                }
              })
              .catchError((_) {}),
        );
      }
    }
  }

  static bool _hasSavedAttribution() {
    try {
      return PrefService.containsKey(PrefService.userAttributionType) &&
          PrefService.getString(PrefService.userAttributionType).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool>? _fetchInFlight;

  Future<bool> fetchAndActivate() => fetchLatestConfig();
  static Future<bool> fetchAdConfig() => fetchLatestConfig();

  /// Fetches & activates latest Remote Config values from Firebase
  static Future<bool> fetchLatestConfig() async {
    if (_fetchInFlight != null) {
      return await _fetchInFlight!;
    }
    _fetchInFlight = _fetchLatestConfigInternal();
    try {
      return await _fetchInFlight!;
    } finally {
      _fetchInFlight = null;
    }
  }

  static Future<bool> _fetchLatestConfigInternal() async {
    try {
      if (_setupFuture != null) await _setupFuture;
      if (_referrerFuture != null) await _referrerFuture;

      final updated = await _remoteConfig.fetchAndActivate();
      if (updated) {
        _invalidateAdConfigCache();
        _invalidatePaywallConfigCache();
      }
      await _applyServerUrl();
      if (kDebugMode) {
        debugPrint(
          '🔥 [RemoteConfigService] Fetched & activated (updated: $updated)',
        );
      }
      return updated;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [RemoteConfigService] Fetch error: $e');
      }
      return false;
    }
  }

  // ── Attribution & Marketing Check ──────────────────────────────────────────
  /// Returns "meta", "marketing", or "organic"
  static String getAttributionType() {
    // Debug builds always run the organic flow (ads config, paywall, offer
    // dialog), whatever the install referrer says.
    if (kDebugMode) return 'organic';
    if (!GetPlatform.isAndroid) return 'organic';
    try {
      if (PrefService.containsKey(PrefService.userAttributionType)) {
        final saved = PrefService.getString(PrefService.userAttributionType);
        if (saved.isNotEmpty) return saved;
      }
      // Referrer not answered yet (slow device): marketing, not organic.
      if (_referrerUnresolved) return 'marketing';
      if (PrefService.containsKey(PrefService.isMarketingUser)) {
        return PrefService.getBool(PrefService.isMarketingUser)
            ? 'marketing'
            : 'organic';
      }
      return _remoteConfig.getBool('is_marketing_user')
          ? 'marketing'
          : 'organic';
    } catch (_) {}
    return 'organic';
  }

  static bool checkIsMarketingUser() {
    return getAttributionType() != 'organic';
  }

  static bool get isMarketingUser => checkIsMarketingUser();

  // ── Paywall Config (paywall1) ───────────────────────────────────────────────
  static PaywallConfig? _cachedPaywallConfig;
  static String? _cachedPaywallConfigKey;

  static void _invalidatePaywallConfigCache() {
    _cachedPaywallConfig = null;
    _cachedPaywallConfigKey = null;
    _cachedCoinPaywallConfig = null;
    _cachedCoinPaywallConfigKey = null;
    _cachedPaywallFlow = null;
    _cachedPaywallFlowKey = null;
    _cachedOfferDialogConfig = null;
    _cachedOfferDialogConfigKey = null;
    _cachedRateUsConfig = null;
  }

  /// Debug → always organic (see getAttributionType).
  /// Release → organic / meta / marketing by install attribution.
  static String resolvePaywallConfigKey() {
    final attribution = getAttributionType();
    if (attribution == 'meta') return keyMetaPaywallConfig;
    if (attribution == 'marketing') return keyMarketingPaywallConfig;
    return keyOrganicPaywallConfig;
  }

  /// Coin paywall key — same attribution rule as [resolvePaywallConfigKey].
  static String resolveCoinPaywallConfigKey() {
    final attribution = getAttributionType();
    if (attribution == 'meta') return keyMetaCoinPaywallConfig;
    if (attribution == 'marketing') return keyMarketingCoinPaywallConfig;
    return keyOrganicCoinPaywallConfig;
  }

  static String resolvePaywallFlowKey() {
    final attribution = getAttributionType();
    if (attribution == 'meta') return keyMetaPaywallFlow;
    if (attribution == 'marketing') return keyMarketingPaywallFlow;
    return keyOrganicPaywallFlow;
  }

  static String resolveOfferDialogConfigKey() {
    final attribution = getAttributionType();
    if (attribution == 'meta') return keyMetaOfferDialogConfig;
    if (attribution == 'marketing') return keyMarketingOfferDialogConfig;
    return keyOrganicOfferDialogConfig;
  }

  static PaywallFlowConfig? _cachedPaywallFlow;
  static String? _cachedPaywallFlowKey;

  static PaywallFlowConfig getPaywallFlowConfig({bool forceRefresh = false}) {
    final key = resolvePaywallFlowKey();
    if (!forceRefresh &&
        _cachedPaywallFlow != null &&
        _cachedPaywallFlowKey == key) {
      return _cachedPaywallFlow!;
    }

    Map<String, dynamic>? decoded;
    var sourceLabel = 'default';
    try {
      final value = _remoteConfig.getValue(key);
      final raw = value.asString().trim();
      if (raw.isNotEmpty) {
        final parsed = jsonDecode(raw);
        final dynamic unwrapped = parsed is String
            ? jsonDecode(parsed)
            : parsed;
        if (unwrapped is Map<String, dynamic>) {
          decoded = unwrapped;
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        } else if (unwrapped is Map) {
          decoded = Map<String, dynamic>.from(unwrapped);
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [PaywallFlow] parse error for $key: $e');
      }
    }

    if (decoded == null) {
      try {
        decoded = jsonDecode(defaultPaywallFlowJson) as Map<String, dynamic>;
        sourceLabel = 'in-app-fallback';
      } catch (_) {
        decoded = <String, dynamic>{};
      }
    }

    final config = PaywallFlowConfig.fromJson(decoded);
    _cachedPaywallFlow = config;
    _cachedPaywallFlowKey = key;
    if (kDebugMode) {
      debugPrint(
        '💳 [PaywallFlow] key=$key source=$sourceLabel '
        'onboarding=${config.onboarding.enabled} '
        'reopen=${config.reopen.enabled}',
      );
    }
    return config;
  }

  static OfferDialogConfig? _cachedOfferDialogConfig;
  static String? _cachedOfferDialogConfigKey;
  static RateUsConfig? _cachedRateUsConfig;

  static OfferDialogConfig getOfferDialogConfig({bool forceRefresh = false}) {
    final key = resolveOfferDialogConfigKey();
    if (!forceRefresh &&
        _cachedOfferDialogConfig != null &&
        _cachedOfferDialogConfigKey == key) {
      return _cachedOfferDialogConfig!;
    }

    Map<String, dynamic>? decoded;
    var sourceLabel = 'default';
    try {
      final value = _remoteConfig.getValue(key);
      final raw = value.asString().trim();
      if (raw.isNotEmpty) {
        final parsed = jsonDecode(raw);
        final dynamic unwrapped = parsed is String
            ? jsonDecode(parsed)
            : parsed;
        if (unwrapped is Map<String, dynamic>) {
          decoded = unwrapped;
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        } else if (unwrapped is Map) {
          decoded = Map<String, dynamic>.from(unwrapped);
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [OfferDialog] parse error for $key: $e');
      }
    }

    // Remote Config first. Only when RC has nothing usable, use the in-app
    // English fallback (content only — it contains no prices).
    if (decoded == null || decoded.isEmpty) {
      try {
        decoded =
            jsonDecode(defaultOfferDialogConfigJson) as Map<String, dynamic>;
        sourceLabel = 'in-app-fallback';
      } catch (_) {
        decoded = <String, dynamic>{};
        sourceLabel = 'none';
      }
    }

    final config = OfferDialogConfig.fromJson(decoded);
    _cachedOfferDialogConfig = config;
    _cachedOfferDialogConfigKey = key;
    if (kDebugMode) {
      debugPrint(
        '🎁 [OfferDialog] key=$key source=$sourceLabel '
        'plan=${config.planId} timer=${config.timerDurationSeconds}s',
      );
    }
    return config;
  }

  static RateUsConfig getRateUsConfig({bool forceRefresh = false}) {
    if (!forceRefresh && _cachedRateUsConfig != null) {
      return _cachedRateUsConfig!;
    }

    Map<String, dynamic>? decoded;
    var sourceLabel = 'default';
    try {
      final value = _remoteConfig.getValue(keyRateUsConfig);
      final raw = value.asString().trim();
      if (raw.isNotEmpty) {
        final parsed = jsonDecode(raw);
        final dynamic unwrapped = parsed is String
            ? jsonDecode(parsed)
            : parsed;
        if (unwrapped is Map<String, dynamic>) {
          decoded = unwrapped;
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        } else if (unwrapped is Map) {
          decoded = Map<String, dynamic>.from(unwrapped);
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [RateUs] parse error: $e');
      }
    }

    if (decoded == null) {
      try {
        decoded = jsonDecode(defaultRateUsConfigJson) as Map<String, dynamic>;
        sourceLabel = 'in-app-fallback';
      } catch (_) {
        decoded = <String, dynamic>{};
      }
    }

    final config = RateUsConfig.fromJson(decoded);
    _cachedRateUsConfig = config;
    if (kDebugMode) {
      debugPrint(
        '⭐ [RateUs] key=$keyRateUsConfig source=$sourceLabel '
        'enabled=${config.enabled} '
        'sessionShow=${config.sessionTriggerCountsShow} '
        'saveShow=${config.saveTriggerCountsShow} '
        'likeShow=${config.likePhotoShow}',
      );
    }
    return config;
  }

  static PaywallConfig getPaywallConfig({bool forceRefresh = false}) {
    final key = resolvePaywallConfigKey();
    if (!forceRefresh &&
        _cachedPaywallConfig != null &&
        _cachedPaywallConfigKey == key) {
      return _cachedPaywallConfig!;
    }
    final config = _parsePaywallConfig(key, defaultPaywallConfigJson);
    _cachedPaywallConfig = config;
    _cachedPaywallConfigKey = key;
    return config;
  }

  static PaywallConfig? _cachedCoinPaywallConfig;
  static String? _cachedCoinPaywallConfigKey;

  /// Coin paywall content (same JSON shape as the paywall config; plans are
  /// consumable coin packs with a `coins` count).
  static PaywallConfig getCoinPaywallConfig({bool forceRefresh = false}) {
    final key = resolveCoinPaywallConfigKey();
    if (!forceRefresh &&
        _cachedCoinPaywallConfig != null &&
        _cachedCoinPaywallConfigKey == key) {
      return _cachedCoinPaywallConfig!;
    }
    final config = _parsePaywallConfig(key, defaultCoinPaywallConfigJson);
    _cachedCoinPaywallConfig = config;
    _cachedCoinPaywallConfigKey = key;
    return config;
  }

  static PaywallConfig _parsePaywallConfig(String key, String fallbackJson) {
    Map<String, dynamic>? decoded;
    var sourceLabel = 'default';
    var rawLen = 0;
    try {
      final value = _remoteConfig.getValue(key);
      final raw = value.asString().trim();
      rawLen = raw.length;
      if (raw.isNotEmpty) {
        final parsed = jsonDecode(raw);
        // Double-encoded JSON string support.
        final dynamic unwrapped = parsed is String
            ? jsonDecode(parsed)
            : parsed;
        if (unwrapped is Map<String, dynamic>) {
          decoded = unwrapped;
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        } else if (unwrapped is Map) {
          decoded = Map<String, dynamic>.from(unwrapped);
          sourceLabel = value.source == ValueSource.valueRemote
              ? 'remote'
              : 'default';
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [PaywallConfig] parse error for $key: $e');
      }
    }

    // Remote Config first. Only when RC has nothing usable, use the in-app
    // English fallback (content only — prices always come from RevenueCat).
    if (decoded == null || decoded.isEmpty) {
      try {
        decoded = jsonDecode(fallbackJson) as Map<String, dynamic>;
        sourceLabel = 'in-app-fallback';
      } catch (_) {
        decoded = <String, dynamic>{};
        sourceLabel = 'none';
      }
    }

    final config = PaywallConfig.fromJson(decoded);
    if (kDebugMode) {
      debugPrint(
        '💳 [PaywallConfig] key=$key source=$sourceLabel rawLen=$rawLen '
        'id=${config.paywallId} placement=${config.placementId}',
      );
    }
    return config;
  }

  // ── Ads Config Getters ─────────────────────────────────────────────────────
  static String? _cachedAdConfigRaw;
  static FirebaseAdConfigModel? _cachedAdConfig;
  static String? _lastLoggedAdConfigKey;

  static void _invalidateAdConfigCache() {
    _cachedAdConfigRaw = null;
    _cachedAdConfig = null;
    _lastLoggedAdConfigKey = null;
  }

  static FirebaseAdConfigModel getFirebaseAdConfig() {
    String jsonStr;
    try {
      jsonStr = _resolveRemoteConfigJson();
    } catch (_) {
      jsonStr = defaultFirebaseAdConfigJson;
    }
    if (jsonStr.isEmpty) jsonStr = defaultFirebaseAdConfigJson;

    final cached = _cachedAdConfig;
    if (cached != null && jsonStr == _cachedAdConfigRaw) return cached;

    FirebaseAdConfigModel parsed;
    try {
      parsed = firebaseAdConfigModelFromJson(jsonStr);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error parsing ad config from Remote Config: $e');
      }
      parsed = firebaseAdConfigModelFromJson(defaultFirebaseAdConfigJson);
    }
    // Ad unit IDs are used exactly as set in Remote Config (debug and
    // release alike) — no build-type override.
    _cachedAdConfigRaw = jsonStr;
    _cachedAdConfig = parsed;
    return parsed;
  }

  static String _resolveRemoteConfigJson() {
    final attribution = getAttributionType();

    // Debug (flutter run): test_ads first, so ads can be tried / turned
    // off there without touching the live keys. The live keys follow only
    // as a fallback when test_ads is missing / empty. Release never reads
    // test_ads.
    final List<String> candidateKeys;
    if (GetPlatform.isIOS) {
      candidateKeys = [
        if (isTestMode) keyTestAds,
        keyLiveAds,
        'live_ads',
        keyFirebaseAdConfig,
      ];
    } else {
      final prefix = attribution == 'meta'
          ? 'meta_ads'
          : (attribution == 'marketing' ? 'marketing_ads' : 'organic_ads');
      candidateKeys = [
        if (isTestMode) keyTestAds,
        for (int v = _appBuildNumber; v >= 1; v--) ...[
          '${prefix}_v1_0_$v',
          '${prefix}_v${v}_$v',
        ],
        if (attribution == 'meta') ...[
          keyMetaMarketingLiveAds,
          keyMarketingLiveAds,
        ] else if (attribution == 'marketing') ...[
          keyMarketingLiveAds,
        ] else ...[
          keyOrganicLiveAds,
        ],
        keyLiveAds,
        'live_ads',
        keyFirebaseAdConfig,
      ];
    }

    for (final key in candidateKeys) {
      try {
        final val = _remoteConfig.getValue(key);
        if (val.source == ValueSource.valueRemote &&
            val.asString().trim().isNotEmpty) {
          var str = val.asString().trim();
          // Support {"use_version": "v1_0_1"} zero-duplication pointer
          try {
            final decoded = jsonDecode(str);
            if (decoded is Map && decoded['use_version'] is String) {
              final targetVer = (decoded['use_version'] as String).trim();
              final prefix = attribution == 'meta'
                  ? 'meta_ads'
                  : (attribution == 'marketing'
                        ? 'marketing_ads'
                        : 'organic_ads');
              final pointerKey = '${prefix}_$targetVer';
              final targetVal = _remoteConfig.getValue(pointerKey);
              if (targetVal.source == ValueSource.valueRemote &&
                  targetVal.asString().trim().isNotEmpty) {
                str = targetVal.asString().trim();
              }
            }
          } catch (_) {}
          if (kDebugMode && _lastLoggedAdConfigKey != key) {
            _lastLoggedAdConfigKey = key;
            debugPrint(
              '🔥 [RemoteConfig] Using REMOTE value from key: "$key" (isTestMode: $isTestMode, attribution: $attribution)',
            );
          }
          return str;
        }
      } catch (_) {}
    }

    final fetchStatus = _remoteConfig.lastFetchStatus;

    if (fetchStatus == RemoteConfigFetchStatus.success) {
      if (kDebugMode && _lastLoggedAdConfigKey != '__missing__') {
        _lastLoggedAdConfigKey = '__missing__';
        debugPrint(
          '🛡️ [RemoteConfig] Fetch succeeded, but key not found on server. Using in-app live default ads.',
        );
      }
      return attribution == 'meta'
          ? fallbackMetaAdConfigJson
          : defaultFirebaseAdConfigJson;
    }

    for (final key in candidateKeys) {
      try {
        final str = _remoteConfig.getString(key).trim();
        if (str.isNotEmpty &&
            str != defaultFirebaseAdConfigJson &&
            str != fallbackMetaAdConfigJson) {
          return str;
        }
      } catch (_) {}
    }

    return attribution == 'meta'
        ? fallbackMetaAdConfigJson
        : fallbackFirebaseAdConfigJson;
  }

  /// Number of app opens that count as "first-time" user sessions.
  static int get firstTimeUserOpenCount {
    try {
      final config = getFirebaseAdConfig();
      if (config.firstTimeUserOpenCount != null &&
          config.firstTimeUserOpenCount! > 0) {
        return config.firstTimeUserOpenCount!;
      }

      if (_remoteConfig.getAll().containsKey(keyFirstTimeUserOpenCount)) {
        final val = _remoteConfig.getInt(keyFirstTimeUserOpenCount);
        if (val > 0) return val;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '⚠️ [RemoteConfigService] Error reading firstTimeUserOpenCount: $e',
        );
      }
    }
    return 1;
  }

  static bool _isPlacementEnabled(AdsDatum? datum) {
    if (datum == null) return false;
    return datum.resolveEnableAds(isFirstTime: PrefService.isFirstTimeAdUser);
  }

  static bool isAdEnabled(String adLabel) {
    // QA / no-ads release: flutter build ... --dart-define=SHOW_ADS=false
    if (!const bool.fromEnvironment('SHOW_ADS', defaultValue: true)) {
      return false;
    }
    if (GetPlatform.isIOS) return false;
    try {
      try {
        final showAdsVal = _remoteConfig.getValue(keyShowAds);
        if (showAdsVal.source == ValueSource.valueRemote &&
            !showAdsVal.asBool()) {
          return false;
        }
      } catch (_) {}

      final config = getFirebaseAdConfig();
      // Global `show_ads`, then each placement's own flag. isLiveMode
      // (API server) has nothing to do with ads.
      if (config.showAds != true) return false;

      if (adLabel == ADLabelKey.splashOpenApp) {
        return _isPlacementEnabled(config.adsData?[ADLabelKey.splashOpenApp]);
      }

      if (adLabel == ADLabelKey.backgroundOpenApp || adLabel == 'app_resume') {
        return _isPlacementEnabled(config.adsData?['background_open_app']) ||
            _isPlacementEnabled(config.adsData?['app_resume']);
      }

      if (config.adsData?.containsKey(adLabel) == true) {
        return _isPlacementEnabled(config.adsData?[adLabel]);
      }

      if (config.adsData != null) {
        for (final entry in config.adsData!.entries) {
          if (adLabel.startsWith(entry.key)) {
            return _isPlacementEnabled(entry.value);
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Error checking isAdEnabled for $adLabel: $e');
      }
    }
    return false;
  }

  static bool get isInterTimerEnabled {
    try {
      return getFirebaseAdConfig().isInterTimer ?? false;
    } catch (_) {
      return false;
    }
  }

  /// `interstitial_session_cap` — max interstitials per app session (0 = none).
  static int get interstitialSessionCap {
    try {
      return getFirebaseAdConfig().interstitialSessionCap ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// `interstitial_daily_cap` — max interstitials per day (0 = no limit).
  static int get interstitialDailyCap {
    try {
      return getFirebaseAdConfig().interstitialDailyCap ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Min seconds between two interstitials.
  ///
  /// Source: `interstitial_min_gap_seconds` in the ads config JSON (0 = no
  /// gap). Only when that key is missing do the legacy `interstitial_gap` /
  /// `inter_timer_second` keys apply.
  static int get interstitialGapSeconds {
    try {
      final minGap = getFirebaseAdConfig().interstitialMinGapSeconds;
      if (minGap != null && minGap >= 0) return minGap;
    } catch (_) {}
    return _legacyInterstitialGapSeconds;
  }

  static int get _legacyInterstitialGapSeconds {
    try {
      final timerMode = isInterTimerEnabled;
      final keys = timerMode
          ? [keyInterTimerSecond, keyInterstitialGap]
          : [keyInterstitialGap, keyInterTimerSecond];

      for (final key in keys) {
        final val = _remoteConfig.getValue(key);
        if (val.source == ValueSource.valueRemote && val.asInt() > 0) {
          return val.asInt();
        }
      }
      final config = getFirebaseAdConfig();
      final ordered = timerMode
          ? [config.interTimerSecond, config.interstitialGap]
          : [config.interstitialGap, config.interTimerSecond];
      for (final s in ordered) {
        if (s != null && s > 0) return s;
      }
      return timerMode ? 30 : 15;
    } catch (_) {
      return 15;
    }
  }

  static int get interTimerSeconds => interstitialGapSeconds;

  static bool get isBannerTimerEnabled => false;
  static int get bannerTimerSeconds => 0;

  static bool get isNativeTimerEnabled => false;
  static int get nativeTimerSeconds => 0;

  static int get userClickCounter {
    try {
      return getFirebaseAdConfig().userClickCounter ?? 3;
    } catch (_) {
      return 3;
    }
  }

  static int get bottomBarClickCounter {
    try {
      return getFirebaseAdConfig().bottomBarClickCounter ?? 3;
    } catch (_) {
      return 3;
    }
  }

  /// Reads update JSON preferring Firebase remote values over in-app defaults.
  ///
  /// Important: `setDefaults` always fills `update_config`, so a naive
  /// `getString` loop would ignore remote `android/ios_update_config`.
  static Map<String, dynamic>? _readUpdateConfigJson() {
    final isIos = !kIsWeb && Platform.isIOS;
    final platformKey = isIos ? keyIosUpdateConfig : keyAndroidUpdateConfig;

    Map<String, dynamic>? remoteJson;
    Map<String, dynamic>? defaultJson;
    String? usedKey;
    var usedRemote = false;

    for (final key in [platformKey, keyUpdateConfig]) {
      try {
        final value = _remoteConfig.getValue(key);
        final jsonString = value.asString().trim();
        if (jsonString.isEmpty) continue;
        final decoded = jsonDecode(jsonString);
        if (decoded is! Map<String, dynamic>) continue;

        if (value.source == ValueSource.valueRemote) {
          remoteJson = decoded;
          usedKey = key;
          usedRemote = true;
          break;
        }
        defaultJson ??= decoded;
        usedKey ??= key;
      } catch (parseErr) {
        if (kDebugMode) {
          debugPrint(
            '⚠️ [RemoteConfigService] JSON parse error for $key: $parseErr',
          );
        }
      }
    }

    if (kDebugMode) {
      debugPrint(
        '✅ [RemoteConfigService] Using update key: ${usedKey ?? "none"} '
        '(source: ${usedRemote ? "remote" : "default"})',
      );
    }
    return remoteJson ?? defaultJson;
  }

  // ── App Update Check ───────────────────────────────────────────────────────
  static Future<AppUpdateInfo> checkAppUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _appBuildNumber = int.tryParse(packageInfo.buildNumber) ?? 1;
      final currentVersion = packageInfo.version.trim();

      final isIos = !kIsWeb && Platform.isIOS;
      final rawJson = _readUpdateConfigJson();

      final config = rawJson != null
          ? AppUpdateConfig.fromJson(rawJson)
          : const AppUpdateConfig();
      final whatsNew = AppUpdateConfig.whatsNewFromJson(rawJson);

      final minVersion = config.minVersion.trim();
      final latestVersion = config.latestVersion.trim().isNotEmpty
          ? config.latestVersion.trim()
          : minVersion;
      final forceUpdateFlag = config.isForceUpdate;
      final softUpdateFlag = config.isSoftUpdate;

      final updateUrl = config.updateUrl.trim();
      final resolvedUrl = updateUrl.isNotEmpty
          ? updateUrl
          : (isIos ? AppConstant.appStoreUrl : appShareLink);

      final customTitle = config.title.trim();
      final customMessage = config.message.trim();

      final cmpMin = compareVersions(currentVersion, minVersion);
      final belowMin = minVersion.isNotEmpty && cmpMin < 0;

      // Force ONLY when Remote Config explicitly sets force_update_required=true.
      if (forceUpdateFlag) {
        if (kDebugMode) {
          debugPrint(
            '🚨 [AppUpdate] FORCE | current=$currentVersion min=$minVersion '
            'latest=$latestVersion',
          );
        }
        return AppUpdateInfo(
          updateType: UpdateType.force,
          currentVersion: currentVersion,
          minVersion: minVersion,
          latestVersion: latestVersion,
          updateUrl: resolvedUrl,
          customTitle: customTitle.isNotEmpty ? customTitle : null,
          customMessage: customMessage.isNotEmpty ? customMessage : null,
          whatsNew: whatsNew,
        );
      }

      // Soft (Later allowed): below min version, or soft flag / newer latest.
      final cmpLatest = compareVersions(currentVersion, latestVersion);
      final hasNewerLatest = latestVersion.isNotEmpty && cmpLatest < 0;
      if (belowMin || softUpdateFlag || hasNewerLatest) {
        if (kDebugMode) {
          debugPrint(
            '🔔 [AppUpdate] SOFT | current=$currentVersion min=$minVersion '
            'latest=$latestVersion belowMin=$belowMin softFlag=$softUpdateFlag '
            'newerLatest=$hasNewerLatest',
          );
        }
        return AppUpdateInfo(
          updateType: UpdateType.soft,
          currentVersion: currentVersion,
          minVersion: minVersion,
          latestVersion: latestVersion,
          updateUrl: resolvedUrl,
          customTitle: customTitle.isNotEmpty ? customTitle : null,
          customMessage: customMessage.isNotEmpty ? customMessage : null,
          whatsNew: whatsNew,
        );
      }

      if (kDebugMode) {
        debugPrint(
          '✅ [AppUpdate] NONE | current=$currentVersion min=$minVersion '
          'latest=$latestVersion',
        );
      }
      return AppUpdateInfo.noUpdate(
        currentVersion: currentVersion,
        minVersion: minVersion,
        latestVersion: latestVersion,
        updateUrl: resolvedUrl,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('⚠️ [RemoteConfigService] checkAppUpdate error: $e');
      }
      return AppUpdateInfo.noUpdate();
    }
  }

  // ── Semantic Version Comparator ────────────────────────────────────────────
  static int compareVersions(String v1, String v2) {
    if (v1.isEmpty || v2.isEmpty) return 0;
    try {
      final cleanV1 = v1.split('+').first.split('-').first.trim();
      final cleanV2 = v2.split('+').first.split('-').first.trim();

      final parts1 = cleanV1
          .split('.')
          .map((e) => int.tryParse(e) ?? 0)
          .toList();
      final parts2 = cleanV2
          .split('.')
          .map((e) => int.tryParse(e) ?? 0)
          .toList();

      final maxLength = parts1.length > parts2.length
          ? parts1.length
          : parts2.length;
      while (parts1.length < maxLength) {
        parts1.add(0);
      }
      while (parts2.length < maxLength) {
        parts2.add(0);
      }

      for (var i = 0; i < maxLength; i++) {
        if (parts1[i] > parts2[i]) return 1;
        if (parts1[i] < parts2[i]) return -1;
      }
      return 0;
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '⚠️ [RemoteConfigService] compareVersions error ($v1, $v2): $e',
        );
      }
      return 0;
    }
  }

  // ── Generic Getters ────────────────────────────────────────────────────────
  static String getString(String key, {String defaultValue = ''}) {
    try {
      final val = _remoteConfig.getString(key);
      return val.isNotEmpty ? val : defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  /// Settings "Test Login" row is shown only when RC show_test_login is true.
  static bool get showTestLogin => getBool(keyShowTestLogin);

  static bool getBool(String key, {bool defaultValue = false}) {
    try {
      return _remoteConfig.getBool(key);
    } catch (_) {
      return defaultValue;
    }
  }

  static int getInt(String key, {int defaultValue = 0}) {
    try {
      return _remoteConfig.getInt(key);
    } catch (_) {
      return defaultValue;
    }
  }

  static double getDouble(String key, {double defaultValue = 0.0}) {
    try {
      return _remoteConfig.getDouble(key);
    } catch (_) {
      return defaultValue;
    }
  }

  static Map<String, dynamic> getLanguageScreenConfig() {
    const fallback = <String, dynamic>{
      'confirm_button_type': 'done_button',
      'always_show_confirm_button': true,
      'auto_select_default': false,
      'default_language_code': 'en',
      'confirm_button_hand_animation': true,
      'language_item_hand_animation': true,
    };
    try {
      final raw = _remoteConfig.getString('language_screen_config').trim();
      if (raw.isEmpty) return fallback;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return {...fallback, ...decoded};
      }
      return fallback;
    } catch (_) {
      return fallback;
    }
  }
}
