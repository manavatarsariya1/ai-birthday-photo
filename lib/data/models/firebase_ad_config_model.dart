import 'dart:convert';

FirebaseAdConfigModel firebaseAdConfigModelFromJson(String str) =>
    FirebaseAdConfigModel.fromJson(json.decode(str));

String firebaseAdConfigModelToJson(FirebaseAdConfigModel data) =>
    json.encode(data.toJson());

class FirebaseAdConfigModel {
  String? newPackage;
  bool? showAds;
  int? firstTimeUserOpenCount;
  int? userClickCounter;
  int? bottomBarClickCounter;
  bool? isInterTimer;
  int? interTimerSecond;
  int? interstitialGap;

  /// `interstitial_min_gap_seconds` — min seconds between two interstitials.
  /// 0 = no gap. Wins over the legacy `interstitial_gap` / `inter_timer_second`.
  int? interstitialMinGapSeconds;

  /// Max interstitials per app session / per calendar day. 0 or missing = no limit.
  int? interstitialSessionCap;
  int? interstitialDailyCap;
  bool? nativeAutoRefresh;
  int? nativeRefreshIntervalSec;
  bool? clickAfterRefreshEnable;
  List<String>? splashInterstitialList;
  List<String>? splashOpenAppAdList;
  List<String>? splashNativeAdList;
  List<int>? splashInterTimeoutsSec;
  List<String>? onboardNativeList;
  List<String>? languageNativeList;
  List<String>? interAdList;
  List<String>? nativeAdList;
  List<String>? bannerAdList;
  List<String>? openAppAdList;
  List<String>? createQrRewardList;
  int? splashInterstitialSecound;
  Map<String, AdsDatum>? adsData;

  FirebaseAdConfigModel({
    this.newPackage,
    this.showAds,
    this.firstTimeUserOpenCount,
    this.userClickCounter,
    this.bottomBarClickCounter,
    this.isInterTimer,
    this.interTimerSecond,
    this.interstitialGap,
    this.interstitialMinGapSeconds,
    this.interstitialSessionCap,
    this.interstitialDailyCap,
    this.nativeAutoRefresh,
    this.nativeRefreshIntervalSec,
    this.clickAfterRefreshEnable,
    this.splashInterstitialList,
    this.splashOpenAppAdList,
    this.splashNativeAdList,
    this.splashInterTimeoutsSec,
    this.onboardNativeList,
    this.languageNativeList,
    this.interAdList,
    this.nativeAdList,
    this.bannerAdList,
    this.openAppAdList,
    this.createQrRewardList,
    this.splashInterstitialSecound,
    this.adsData,
  });

  factory FirebaseAdConfigModel.fromJson(
    Map<String, dynamic> json,
  ) => FirebaseAdConfigModel(
    newPackage: json["new_package"],
    showAds: json["show_ads"],
    firstTimeUserOpenCount: json["first_time_user_open_count"] is num
        ? (json["first_time_user_open_count"] as num).toInt()
        : json["first_time_user_sessions_count"] is num
        ? (json["first_time_user_sessions_count"] as num).toInt()
        : json["first_time_open_count"] is num
        ? (json["first_time_open_count"] as num).toInt()
        : null,
    userClickCounter: json["user_click_counter"],
    bottomBarClickCounter: json["bottom_bar_click_counter"],
    isInterTimer: json["is_inter_timer"],
    interTimerSecond: json["inter_timer_second"] ?? json["interstitial_gap"],
    interstitialGap: json["interstitial_gap"] ?? json["inter_timer_second"],
    interstitialMinGapSeconds: json["interstitial_min_gap_seconds"] is num
        ? (json["interstitial_min_gap_seconds"] as num).toInt()
        : int.tryParse(json["interstitial_min_gap_seconds"]?.toString() ?? ""),
    interstitialSessionCap: _parseInt(json["interstitial_session_cap"]),
    interstitialDailyCap: _parseInt(json["interstitial_daily_cap"]),
    nativeAutoRefresh: json["native_auto_refresh"] ?? json["auto_refresh"],
    nativeRefreshIntervalSec: json["native_refresh_interval"] is num
        ? (json["native_refresh_interval"] as num).toInt()
        : json["native_refresh_interval_sec"] is num
        ? (json["native_refresh_interval_sec"] as num).toInt()
        : json["refresh_interval"] is num
        ? (json["refresh_interval"] as num).toInt()
        : int.tryParse(
            json["native_refresh_interval"]?.toString() ??
                json["native_refresh_interval_sec"]?.toString() ??
                json["refresh_interval"]?.toString() ??
                json["refresh_interval_sec"]?.toString() ??
                '',
          ),
    clickAfterRefreshEnable:
        json["click_after_refresh_enable"] ??
        json["click_after_refresh"] ??
        json["clickAfterRefreshEnable"] ??
        json["native_refresh_on_click_enabled"],
    splashInterstitialList: json["splash_inter_list"] != null
        ? List<String>.from(json["splash_inter_list"].map((x) => x.toString()))
        : json["splash_interstitial_list"] == null
        ? null
        : List<String>.from(
            json["splash_interstitial_list"].map((x) => x.toString()),
          ),
    splashOpenAppAdList: json["splash_open_app_ad_list"] == null
        ? null
        : List<String>.from(
            json["splash_open_app_ad_list"].map((x) => x.toString()),
          ),
    splashNativeAdList: json["splash_native_ad_list"] == null
        ? null
        : List<String>.from(
            json["splash_native_ad_list"].map((x) => x.toString()),
          ),
    splashInterTimeoutsSec: _parseIntList(json["splash_inter_timeouts_sec"]),
    onboardNativeList: json["onboarding_native_list"] != null
        ? List<String>.from(
            json["onboarding_native_list"].map((x) => x.toString()),
          )
        : json["onboard_native_list"] == null
        ? null
        : List<String>.from(
            json["onboard_native_list"].map((x) => x.toString()),
          ),
    languageNativeList: json["language_native_list"] == null
        ? null
        : List<String>.from(
            json["language_native_list"].map((x) => x.toString()),
          ),
    interAdList: json["inter_ad_list"] == null
        ? null
        : List<String>.from(json["inter_ad_list"].map((x) => x.toString())),
    nativeAdList: json["native_ad_list"] == null
        ? null
        : List<String>.from(json["native_ad_list"].map((x) => x.toString())),
    bannerAdList: json["banner_ad_list"] == null
        ? null
        : List<String>.from(json["banner_ad_list"].map((x) => x.toString())),
    openAppAdList: json["open_app_ad_list"] == null
        ? null
        : List<String>.from(json["open_app_ad_list"].map((x) => x.toString())),
    createQrRewardList: json["rewarded_ad_list"] != null
        ? List<String>.from(json["rewarded_ad_list"].map((x) => x.toString()))
        : json["create_qr_reward_list"] == null
        ? null
        : List<String>.from(
            json["create_qr_reward_list"].map((x) => x.toString()),
          ),
    splashInterstitialSecound: json["splash_interstitial_secound"],
    adsData: _parseAdsData(json["ads_data"]),
  );

  static Map<String, AdsDatum>? _parseAdsData(dynamic raw) {
    if (raw is! Map) return null;
    final result = <String, AdsDatum>{};
    raw.forEach((k, v) {
      if (v is Map) {
        final key = k.toString();
        final map = Map<String, dynamic>.from(v);
        result[key] = AdsDatum.fromJson(map);
        final nextPage = map['next_page'];
        if (nextPage is Map) {
          final nextMap = Map<String, dynamic>.from(nextPage);
          final nextKey =
              (nextMap['adsName'] ?? nextMap['ads_name'] ?? '${key}_next_page')
                  .toString();
          result[nextKey] = AdsDatum.fromJson(nextMap);
        }
      }
    });
    return result;
  }

  static int? _parseInt(dynamic raw) {
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '');
  }

  static List<int>? _parseIntList(dynamic raw) {
    if (raw is! List) return null;
    return raw.map((e) {
      if (e is num) return e.toInt();
      return int.tryParse(e.toString()) ?? 15;
    }).toList();
  }

  Map<String, dynamic> toJson() => {
    "new_package": newPackage,
    "show_ads": showAds,
    "first_time_user_open_count": firstTimeUserOpenCount,
    "user_click_counter": userClickCounter,
    "bottom_bar_click_counter": bottomBarClickCounter,
    "is_inter_timer": isInterTimer,
    "inter_timer_second": interTimerSecond,
    "interstitial_gap": interstitialGap ?? interTimerSecond,
    "interstitial_min_gap_seconds": interstitialMinGapSeconds,
    "interstitial_session_cap": interstitialSessionCap,
    "interstitial_daily_cap": interstitialDailyCap,
    "splash_inter_list": splashInterstitialList,
    "splash_open_app_ad_list": splashOpenAppAdList,
    "splash_native_ad_list": splashNativeAdList,
    "splash_inter_timeouts_sec": splashInterTimeoutsSec,
    "onboarding_native_list": onboardNativeList,
    "language_native_list": languageNativeList,
    "inter_ad_list": interAdList,
    "native_ad_list": nativeAdList,
    "banner_ad_list": bannerAdList,
    "open_app_ad_list": openAppAdList,
    "rewarded_ad_list": createQrRewardList,
    "splash_interstitial_secound": splashInterstitialSecound,
    "ads_data": adsData != null
        ? Map.from(
            adsData!,
          ).map((k, v) => MapEntry<String, dynamic>(k, v.toJson()))
        : null,
  };
}

class AdsDatum {
  String? adsName;
  String? adsType;
  bool? enableAds;
  bool? enableAdsFirstTime;
  bool? enableAdsReturning;
  String? primaryAd;
  List<String>? fallbackSequence;
  List<FallbackAdItem>? fallbacks;
  bool? enableInterstitial;
  bool? enableAppOpen;
  bool? enableNative;
  bool? fallbackEnabled;
  bool? fallbackAppOpenEnabled;
  bool? fallbackNativeEnabled;
  String? publishers;
  String? layout;
  bool? autoRefresh;
  int? refreshIntervalSec;
  bool? clickAfterRefreshEnable;
  String? bannerType;
  bool? useClickCounter;
  List<String>? supportedTypes;
  String? adUnitId;
  List<String>? adUnitList;

  /// `force_ad` (interstitial placements): true = show on every tap,
  /// ignoring user_click_counter, interstitial_min_gap_seconds and the
  /// session / daily caps.
  bool? forceAd;

  /// Own interstitial rules for this placement (e.g. home_bottom_nav_tap).
  /// When any is set, the placement keeps its own click counter and its own
  /// gap timer; a missing one falls back to the global value.
  bool? isInterTimer;
  int? userClickCounter;
  int? interstitialMinGapSeconds;

  /// `buttons` (back_home_button_ad): per-button `enable` / `force_ad`.
  /// A button missing here shows no ad.
  Map<String, AdButtonRule>? buttons;
  bool? ctaForceAd;
  String? ctaForceAdType;

  /// When true (default), watermark flow shows unlock dialog if ads allowed.
  /// When false, watermark tap opens paywall directly.
  bool? showUnlockDialog;

  AdsDatum({
    this.adsName,
    this.adsType,
    this.enableAds,
    this.enableAdsFirstTime,
    this.enableAdsReturning,
    this.primaryAd,
    this.fallbackSequence,
    this.fallbacks,
    this.enableInterstitial,
    this.enableAppOpen,
    this.enableNative,
    this.fallbackEnabled,
    this.fallbackAppOpenEnabled,
    this.fallbackNativeEnabled,
    this.publishers,
    this.layout,
    this.autoRefresh,
    this.refreshIntervalSec,
    this.clickAfterRefreshEnable,
    this.bannerType,
    this.useClickCounter,
    this.forceAd,
    this.isInterTimer,
    this.userClickCounter,
    this.interstitialMinGapSeconds,
    this.buttons,
    this.ctaForceAd,
    this.ctaForceAdType,
    this.showUnlockDialog,
    this.supportedTypes,
    this.adUnitId,
    this.adUnitList,
  });

  /// Prefers first-time / returning flags; falls back to legacy [enableAds].
  /// If the root format is disabled (e.g. interstitial disabled for first-time user)
  /// but fallbacks are enabled, returns true so the placement waterfall can run.
  bool resolveEnableAds({required bool isFirstTime}) {
    final rootEnabled = isFirstTime
        ? (enableAdsFirstTime ?? enableAds ?? true)
        : (enableAdsReturning ?? enableAds ?? true);
    if (rootEnabled) return true;

    if (fallbacks != null && fallbacks!.isNotEmpty) {
      return fallbacks!.any((fb) => fb.resolveEnable(isFirstTime: isFirstTime));
    }
    return false;
  }

  factory AdsDatum.fromJson(Map<String, dynamic> json) => AdsDatum(
    adsName: json["adsName"] ?? json["ads_name"],
    adsType: json["adsType"] ?? json["ads_type"],
    enableAds: json["enableAds"] ?? json["enable_ads"] ?? json["enabled"],
    enableAdsFirstTime:
        json["enable_ads_first_time"] ??
        json["enableAdsFirstTime"] ??
        json["first_time"],
    enableAdsReturning:
        json["enable_ads_returning"] ??
        json["enableAdsReturning"] ??
        json["second_time"],
    primaryAd: json["primary_ad"] ?? json["primaryAd"],
    fallbackSequence: json["fallback_sequence"] != null
        ? List<String>.from(json["fallback_sequence"].map((x) => x.toString()))
        : null,
    fallbacks: json["fallbacks"] != null
        ? List<FallbackAdItem>.from(
            json["fallbacks"].map((x) {
              if (x is Map<String, dynamic>) {
                return FallbackAdItem.fromJson(x);
              } else if (x is Map) {
                return FallbackAdItem.fromJson(Map<String, dynamic>.from(x));
              } else if (x is String) {
                return FallbackAdItem(enable: true, adsType: x, priority: 1);
              }
              return FallbackAdItem();
            }),
          )
        : json["fallback_list"] != null
        ? List<FallbackAdItem>.from(
            json["fallback_list"].map((x) {
              if (x is Map<String, dynamic>) {
                return FallbackAdItem.fromJson(x);
              } else if (x is Map) {
                return FallbackAdItem.fromJson(Map<String, dynamic>.from(x));
              } else if (x is String) {
                return FallbackAdItem(enable: true, adsType: x, priority: 1);
              }
              return FallbackAdItem();
            }),
          )
        : null,
    enableInterstitial:
        json["enable_interstitial"] ??
        json["enableInterstitial"] ??
        json["is_interstitial_enabled"],
    enableAppOpen:
        json["enable_app_open"] ??
        json["enableAppOpen"] ??
        json["is_app_open_enabled"],
    enableNative:
        json["enable_native"] ??
        json["enableNative"] ??
        json["is_native_enabled"],
    fallbackEnabled:
        json["fallback_enabled"] ??
        json["fallbackEnabled"] ??
        json["enable_fallback"] ??
        json["is_fallback_enabled"],
    fallbackAppOpenEnabled:
        json["fallback_app_open_enabled"] ??
        json["fallbackAppOpenEnabled"] ??
        json["fallback_inter_to_app_open_enabled"] ??
        json["enable_fallback_app_open"],
    fallbackNativeEnabled:
        json["fallback_native_enabled"] ??
        json["fallbackNativeEnabled"] ??
        json["fallback_app_open_to_native_enabled"] ??
        json["enable_fallback_native"],
    publishers: json["publishers"],
    layout: json["layout"] ?? json["type"] ?? json["banner_type"],
    autoRefresh:
        json["auto_refresh"] ??
        json["autoRefresh"] ??
        json["native_auto_refresh"],
    refreshIntervalSec: json["refresh_interval_sec"] is num
        ? (json["refresh_interval_sec"] as num).toInt()
        : json["refresh_interval"] is num
        ? (json["refresh_interval"] as num).toInt()
        : json["native_refresh_interval"] is num
        ? (json["native_refresh_interval"] as num).toInt()
        : int.tryParse(
            json["refresh_interval_sec"]?.toString() ??
                json["refresh_interval"]?.toString() ??
                json["native_refresh_interval"]?.toString() ??
                json["native_refresh_interval_sec"]?.toString() ??
                '',
          ),
    clickAfterRefreshEnable:
        json["click_after_refresh_enable"] ??
        json["click_after_refresh"] ??
        json["clickAfterRefreshEnable"] ??
        json["native_refresh_on_click_enabled"],
    bannerType:
        json["banner_type"] ??
        json["bannerType"] ??
        json["layout"] ??
        json["type"],
    useClickCounter: json["use_click_counter"] ?? json["useClickCounter"],
    forceAd: _parseOptionalBool(json["force_ad"] ?? json["forceAd"]),
    isInterTimer: _parseOptionalBool(json["is_inter_timer"]),
    userClickCounter: _parseOptionalInt(json["user_click_counter"]),
    interstitialMinGapSeconds: _parseOptionalInt(
      json["interstitial_min_gap_seconds"],
    ),
    buttons: _parseButtons(json["buttons"]),
    ctaForceAd: json["cta_force_ad"] ?? json["ctaForceAd"],
    ctaForceAdType: json["cta_force_ad_type"] ?? json["ctaForceAdType"],
    showUnlockDialog: _parseOptionalBool(
      json["show_unlock_dialog"] ??
          json["showUnlockDialog"] ??
          json["show unlock dialog"],
    ),
    supportedTypes: json["supported_types"] != null
        ? List<String>.from(json["supported_types"].map((x) => x.toString()))
        : null,
    adUnitId: json["ad_unit_id"] ?? json["adUnitId"],
    adUnitList: json["ad_unit_list"] != null
        ? List<String>.from(json["ad_unit_list"].map((x) => x.toString()))
        : json["adUnitList"] != null
        ? List<String>.from(json["adUnitList"].map((x) => x.toString()))
        : null,
  );

  Map<String, dynamic> toJson() => {
    "adsName": adsName,
    "adsType": adsType,
    "enableAds": enableAds,
    "enable_ads_first_time": enableAdsFirstTime,
    "enable_ads_returning": enableAdsReturning,
    "primary_ad": primaryAd,
    "fallback_sequence": fallbackSequence,
    "fallbacks": fallbacks != null
        ? List<dynamic>.from(fallbacks!.map((x) => x.toJson()))
        : null,
    "enable_interstitial": enableInterstitial,
    "enable_app_open": enableAppOpen,
    "enable_native": enableNative,
    "fallback_enabled": fallbackEnabled,
    "fallback_app_open_enabled": fallbackAppOpenEnabled,
    "fallback_native_enabled": fallbackNativeEnabled,
    "publishers": publishers,
    "layout": layout,
    "auto_refresh": autoRefresh,
    "refresh_interval_sec": refreshIntervalSec,
    "click_after_refresh_enable": clickAfterRefreshEnable,
    "banner_type": bannerType,
    "use_click_counter": useClickCounter,
    "force_ad": forceAd,
    "is_inter_timer": isInterTimer,
    "user_click_counter": userClickCounter,
    "interstitial_min_gap_seconds": interstitialMinGapSeconds,
    "buttons": buttons?.map((k, v) => MapEntry(k, v.toJson())),
    "cta_force_ad": ctaForceAd,
    "cta_force_ad_type": ctaForceAdType,
    "show_unlock_dialog": showUnlockDialog,
    "supported_types": supportedTypes,
    "ad_unit_id": adUnitId,
    "ad_unit_list": adUnitList,
  };
}

Map<String, AdButtonRule>? _parseButtons(dynamic value) {
  if (value is! Map) return null;
  final out = <String, AdButtonRule>{};
  value.forEach((k, v) {
    if (v is Map) {
      out[k.toString().trim()] = AdButtonRule(
        enable: _parseOptionalBool(v["enable"]) ?? true,
        forceAd: _parseOptionalBool(v["force_ad"] ?? v["forceAd"]) ?? false,
      );
    } else {
      // "key": true / false shorthand.
      final on = _parseOptionalBool(v);
      if (on != null) out[k.toString().trim()] = AdButtonRule(enable: on);
    }
  });
  return out;
}

/// One entry of `buttons`: is the ad on for this button, and does it skip
/// the click counter / gap (`force_ad`).
class AdButtonRule {
  final bool enable;
  final bool forceAd;

  const AdButtonRule({this.enable = true, this.forceAd = false});

  Map<String, dynamic> toJson() => {"enable": enable, "force_ad": forceAd};
}

int? _parseOptionalInt(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

bool? _parseOptionalBool(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final raw = value.toString().trim().toLowerCase();
  if (raw.isEmpty) return null;
  if (raw == 'true' || raw == '1' || raw == 'yes') return true;
  if (raw == 'false' || raw == '0' || raw == 'no') return false;
  return null;
}

class FallbackAdItem {
  bool? enable;
  bool? enableFirstTime;
  bool? enableReturning;
  String? adsType;
  String? adUnitId;
  int? priority;
  String? layout;

  FallbackAdItem({
    this.enable,
    this.enableFirstTime,
    this.enableReturning,
    this.adsType,
    this.adUnitId,
    this.priority,
    this.layout,
  });

  /// Prefers first-time / returning flags; falls back to legacy [enable].
  bool resolveEnable({required bool isFirstTime}) {
    if (isFirstTime) {
      return enableFirstTime ?? enable ?? true;
    }
    return enableReturning ?? enable ?? true;
  }

  factory FallbackAdItem.fromJson(Map<String, dynamic> json) => FallbackAdItem(
    enable: json["enable"] ?? json["enable_ads"] ?? json["enabled"] ?? true,
    enableFirstTime:
        json["enable_first_time"] ??
        json["enableFirstTime"] ??
        json["enable_ads_first_time"],
    enableReturning:
        json["enable_returning"] ??
        json["enableReturning"] ??
        json["enable_ads_returning"],
    adsType:
        json["ads_type"] ?? json["adsType"] ?? json["type"] ?? json["ad_type"],
    adUnitId: json["ad_unit_id"] ?? json["adUnitId"] ?? json["id"],
    priority: json["priority"] is num
        ? (json["priority"] as num).toInt()
        : int.tryParse(json["priority"]?.toString() ?? '') ?? 1,
    layout: json["layout"] ?? json["banner_type"],
  );

  Map<String, dynamic> toJson() => {
    "enable": enable,
    "enable_first_time": enableFirstTime,
    "enable_returning": enableReturning,
    "ads_type": adsType,
    "ad_unit_id": adUnitId,
    "priority": priority,
    "layout": layout,
  };
}
