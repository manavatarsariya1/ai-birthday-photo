import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../constant/app_strings.dart';
import '../../data/models/firebase_ad_config_model.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../ui/splash/splash_full_native_ad_screen.dart';
import '../../utils/common_text.dart';
import '../../utils/pref_service.dart';
import 'ads_logger.dart';
import '../consent_service.dart';
import '../log_event_manager.dart';
import '../remote_config_service.dart';
import 'ad_helper.dart';
import 'ad_label_key.dart';
import 'ad_managers/ad_manager_native.dart';

class _LoadWaiter {
  final VoidCallback? onLoaded;
  final VoidCallback? onFailed;
  const _LoadWaiter(this.onLoaded, this.onFailed);
}

class ADService {
  // Ad instances
  static AppOpenAd? openAd;
  static InterstitialAd? interstitialAd;
  static RewardedAd? rewardedAd;

  static bool cameFromNoInternet = false;

  // Interstitial ad state
  static bool isInterLoaded = false;
  static bool isInterShowing = false;
  static bool _isInterLoading = false;
  static final List<_LoadWaiter> _interLoadWaiters = [];

  // Rewarded ad state
  static bool isRewardedLoaded = false;
  static bool _isRewardedLoading = false;
  static final List<_LoadWaiter> _rewardLoadWaiters = [];

  static void _notifyWaiters(List<_LoadWaiter> waiters, bool loaded) {
    final pending = List<_LoadWaiter>.from(waiters);
    waiters.clear();
    for (final w in pending) {
      loaded ? w.onLoaded?.call() : w.onFailed?.call();
    }
  }

  // Open app ad state
  static bool openAdBlock = false;
  static bool isOpenAdLoaded = false;
  static bool isOpenAdLoading = false;
  static bool isOpenAdShowing = false;
  static bool isPremiumScreenShowing = false;

  // Other state
  static bool splashOpen = false;
  static bool suppressAdsUntilHomeScreen = false;
  static bool suppressBackgroundOpenAd = false;
  static DateTime? _suppressBackgroundOpenAdUntil;
  static bool isFullScreenAdShowing = false;

  /// Our own full-screen native ad screen (SplashFullNativeAdScreen) is open.
  static bool isFullNativeShowing = false;

  /// Any full-screen ad on screen right now: interstitial, rewarded, app open
  /// or full native. No other full-screen ad may show on top of it.
  static bool get isAnyFullScreenAdShowing =>
      isFullScreenAdShowing ||
      isInterShowing ||
      isOpenAdShowing ||
      isFullNativeShowing;
  static bool isAppReadyForResumeAds = false;
  static DateTime? _lastFullScreenAdDismissedTime;
  static const int _fullScreenAdCooldownMs = 5000;
  static DateTime? _lastOpenAdShownTime;
  static const int _openAdCooldownMs = 15000;
  static int adCounter = 0;
  static int bottomBarAdCounter = 0;
  static Map<String, AdsDatum> adsData = {};
  static bool isSdkInitialized = false;

  /// Suppresses background open app ad loading and showing for a given duration
  /// (e.g. when launching Privacy Policy, Terms, Share, Camera/Gallery, Paywall, etc.)
  static void suppressBackgroundOpenAdFor([
    Duration duration = const Duration(seconds: 45),
  ]) {
    _suppressBackgroundOpenAdUntil = DateTime.now().add(duration);
    if (kDebugMode) {
      debugPrint(
        '🛡️ [ADService] Background open ad suppressed for ${duration.inSeconds}s (External URL/Share/Camera/Inter/Paywall)',
      );
    }
  }

  /// Checks if background open ad is currently suppressed
  static bool isBackgroundOpenAdSuppressed() {
    if (suppressBackgroundOpenAd) return true;
    if (_suppressBackgroundOpenAdUntil != null) {
      if (DateTime.now().isBefore(_suppressBackgroundOpenAdUntil!)) {
        return true;
      } else {
        _suppressBackgroundOpenAdUntil = null;
      }
    }
    return false;
  }

  /// Clears active suppression
  static void clearBackgroundOpenAdSuppression() {
    suppressBackgroundOpenAd = false;
    _suppressBackgroundOpenAdUntil = null;
  }

  // Cooldown
  static DateTime? _lastCounterIncrementTime;
  static const int _counterCooldownMs = 250;

  static void markFullScreenAdDismissed() {
    _lastFullScreenAdDismissedTime = DateTime.now();
    isFullScreenAdShowing = false;
    if (kDebugMode) {
      debugPrint(
        '[ADService] Full-screen ad dismissed. Resume ad cooldown active for ${_fullScreenAdCooldownMs}ms',
      );
    }
  }

  static bool isFullScreenAdCooldownActive() {
    if (_lastFullScreenAdDismissedTime == null) {
      return false;
    }
    final now = DateTime.now();
    final elapsed = now.difference(_lastFullScreenAdDismissedTime!);
    final isActive = elapsed.inMilliseconds < _fullScreenAdCooldownMs;
    if (!isActive) {
      _lastFullScreenAdDismissedTime = null;
    }
    return isActive;
  }

  static void markOpenAdShown() {
    _lastOpenAdShownTime = DateTime.now();
  }

  static bool isOpenAdCooldownActive() {
    if (_lastOpenAdShownTime == null) {
      return false;
    }
    final now = DateTime.now();
    final elapsed = now.difference(_lastOpenAdShownTime!);
    final isActive = elapsed.inMilliseconds < _openAdCooldownMs;
    if (!isActive) {
      _lastOpenAdShownTime = null;
    }
    return isActive;
  }

  static Future<bool> isNetworkConnected() async {
    final List<ConnectivityResult> results = await Connectivity()
        .checkConnectivity();
    return results.isNotEmpty && !results.contains(ConnectivityResult.none);
  }

  static final RxBool isPremiumRx = false.obs;

  static bool isSubscribed() {
    final isPrefPremium = PrefService.getBool(
      PrefService.isPremium,
      defaultValue: false,
    );
    return isPremiumRx.value || isPrefPremium;
  }

  static Worker? _premiumWorker;

  /// Releases every cached full-screen / preloaded ad the moment the user
  /// becomes premium, so nothing stays in memory or gets shown afterwards.
  static void bindPremiumListener() {
    _premiumWorker ??= ever<bool>(isPremiumRx, (isPremium) {
      if (isPremium) disposeAllAds();
    });
    if (isPremiumRx.value) disposeAllAds();
  }

  static void disposeAllAds() {
    openAd?.dispose();
    openAd = null;
    isOpenAdLoaded = false;
    isOpenAdLoading = false;

    interstitialAd?.dispose();
    interstitialAd = null;
    isInterLoaded = false;
    _isInterLoading = false;
    _interLoadWaiters.clear();

    rewardedAd?.dispose();
    rewardedAd = null;
    isRewardedLoaded = false;
    _isRewardedLoading = false;
    _rewardLoadWaiters.clear();

    AdManagerNative.disposeAllPreloaded();

    if (kDebugMode) {
      debugPrint('💎 [ADService] User is premium -> all cached ads disposed');
    }
  }

  /// Build-time override: `--dart-define=SHOW_ADS=false` forces ads off (QA builds).
  static const bool showAdsBuildFlag = bool.fromEnvironment(
    'SHOW_ADS',
    defaultValue: true,
  );

  static bool getAdShowStatus() {
    if (!showAdsBuildFlag) return false;
    if (GetPlatform.isIOS) return false;
    if (isSubscribed()) return false;
    // measure_tape: adsAllowed requires UMP canRequestAds.
    if (!ConsentService.canRequestAds()) return false;
    try {
      final showAdsVal = RemoteConfigService.remoteConfig.getValue(
        RemoteConfigService.keyShowAds,
      );
      if (showAdsVal.source == ValueSource.valueRemote &&
          !showAdsVal.asBool()) {
        return false;
      }
    } catch (_) {}
    final config = RemoteConfigService.getFirebaseAdConfig();
    // Ads: global `show_ads` (Remote Config) only — not isLiveMode
    // (that only picks the API server).
    if (config.showAds != true) return false;
    return true;
  }

  static Future<void> initAdmob() async {
    if (GetPlatform.isIOS) return;
    if (isSdkInitialized) return;
    try {
      await ConsentService.initializeMobileAds();
      isSdkInitialized = true;
      if (kDebugMode) {
        debugPrint('[ADService] AdMob initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ADService] AdMob initialization error: $e');
      }
    }
  }

  static bool _isCounterCooldownActive() {
    if (_lastCounterIncrementTime == null) {
      return false;
    }
    final now = DateTime.now();
    final timeSinceIncrement = now.difference(_lastCounterIncrementTime!);
    final isActive = timeSinceIncrement.inMilliseconds < _counterCooldownMs;
    if (!isActive) {
      _lastCounterIncrementTime = null;
    }
    return isActive;
  }

  static void incrementUserClickCounter() {
    _incrementCounter();
  }

  static void _incrementCounter() {
    if (_isCounterCooldownActive()) {
      return;
    }
    adCounter++;
    _lastCounterIncrementTime = DateTime.now();
    if (kDebugMode) {
      debugPrint('[ADService] User click counter incremented to: $adCounter');
    }
  }

  static void incrementBottomBarCounter() {
    if (_isCounterCooldownActive()) {
      return;
    }
    bottomBarAdCounter++;
    _lastCounterIncrementTime = DateTime.now();
    if (kDebugMode) {
      debugPrint(
        '[ADService] Bottom bar click counter incremented to: $bottomBarAdCounter',
      );
    }
  }

  // Premium screen tracking
  static DateTime? _premiumScreenShownTime;
  static const int _premiumScreenCooldownMs = 10000;

  // Timer-based ad tracking
  static DateTime? _lastInterstitialShownTime;
  static DateTime? _lastBannerShownTime;
  static DateTime? _lastNativeShownTime;

  static void markPremiumScreenShown() {
    _premiumScreenShownTime = DateTime.now();
    if (kDebugMode) {
      debugPrint(
        '[ADService] Premium screen shown, blocking open app ads for $_premiumScreenCooldownMs ms',
      );
    }
  }

  static bool isPremiumScreenCooldownActive() {
    if (_premiumScreenShownTime == null) {
      return false;
    }
    final now = DateTime.now();
    final timeSinceShown = now.difference(_premiumScreenShownTime!);
    final isActive = timeSinceShown.inMilliseconds < _premiumScreenCooldownMs;
    if (!isActive) {
      _premiumScreenShownTime = null;
    }
    return isActive;
  }

  static bool isInterstitialTimerActive() {
    if (_lastInterstitialShownTime == null) {
      return false;
    }
    final gapSeconds = RemoteConfigService.interstitialGapSeconds;
    if (gapSeconds <= 0) {
      return false;
    }
    return DateTime.now().difference(_lastInterstitialShownTime!) <
        Duration(seconds: gapSeconds);
  }

  static bool isBannerTimerActive() {
    if (!RemoteConfigService.isBannerTimerEnabled) {
      return false;
    }
    if (_lastBannerShownTime == null) {
      return false;
    }
    final timerSeconds = RemoteConfigService.bannerTimerSeconds;
    if (timerSeconds <= 0) {
      return false;
    }
    return DateTime.now().difference(_lastBannerShownTime!) <
        Duration(seconds: timerSeconds);
  }

  static bool isNativeTimerModeEnabled() {
    return RemoteConfigService.isNativeTimerEnabled;
  }

  static int _nativeTimerSeconds() {
    return RemoteConfigService.nativeTimerSeconds;
  }

  static DateTime? _nativeLoadReservedUntil;
  static const Duration _nativeLoadReserveTimeout = Duration(seconds: 5);

  static bool isNativeTimerActive() {
    if (!isNativeTimerModeEnabled()) {
      return false;
    }
    if (_lastNativeShownTime == null) {
      return false;
    }
    final timerSeconds = _nativeTimerSeconds();
    if (timerSeconds <= 0) {
      return false;
    }
    final remaining =
        Duration(seconds: timerSeconds) -
        DateTime.now().difference(_lastNativeShownTime!);
    if (remaining <= Duration.zero) {
      _lastNativeShownTime = null;
      return false;
    }
    return true;
  }

  static bool isNativeAdLoadAllowed() {
    if (!isNativeTimerModeEnabled()) {
      return true;
    }
    final now = DateTime.now();
    if (isNativeTimerActive()) {
      return false;
    }
    if (_nativeLoadReservedUntil != null &&
        now.isBefore(_nativeLoadReservedUntil!)) {
      return false;
    }
    return true;
  }

  static bool tryReserveNativeAdLoad() {
    if (!isNativeTimerModeEnabled()) {
      return true;
    }
    final now = DateTime.now();
    if (isNativeTimerActive()) {
      return false;
    }
    if (_nativeLoadReservedUntil != null &&
        now.isBefore(_nativeLoadReservedUntil!)) {
      return false;
    }
    _nativeLoadReservedUntil = now.add(_nativeLoadReserveTimeout);
    return true;
  }

  static void cancelNativeAdLoadReservation() {
    _nativeLoadReservedUntil = null;
  }

  static void markNativeAdShown() {
    _nativeLoadReservedUntil = null;
    if (isNativeTimerModeEnabled()) {
      _lastNativeShownTime = DateTime.now();
    }
  }

  static void markInterstitialShown() {
    _lastInterstitialShownTime = DateTime.now();
  }

  // ── Interstitial caps ────────────────────────────────────────────────────
  // interstitial_session_cap / interstitial_daily_cap: max interstitials per
  // app session / per calendar day. 0 (or missing) = no limit. Every shown
  // interstitial counts (splash included); the cap only blocks the in-app
  // placements that also respect interstitial_min_gap_seconds.

  static int _sessionInterCount = 0;

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static int get _dailyInterCount =>
      PrefService.getString(PrefService.interDailyDate) == _today()
      ? PrefService.getInt(PrefService.interDailyCount)
      : 0;

  /// Call once per interstitial impression (onAdShowedFullScreenContent).
  static void recordInterstitialImpression() {
    _sessionInterCount++;
    final today = _today();
    final count = _dailyInterCount + 1;
    unawaited(PrefService.setValue(PrefService.interDailyDate, today));
    unawaited(PrefService.setValue(PrefService.interDailyCount, count));
  }

  /// True when the session or daily interstitial cap is used up.
  static bool isInterstitialCapReached() {
    final sessionCap = RemoteConfigService.interstitialSessionCap;
    if (sessionCap > 0 && _sessionInterCount >= sessionCap) {
      if (kDebugMode) {
        debugPrint(
          '🧢 [ADService] interstitial_session_cap reached '
          '($_sessionInterCount/$sessionCap)',
        );
      }
      return true;
    }
    final dailyCap = RemoteConfigService.interstitialDailyCap;
    if (dailyCap > 0) {
      final daily = _dailyInterCount;
      if (daily >= dailyCap) {
        if (kDebugMode) {
          debugPrint(
            '🧢 [ADService] interstitial_daily_cap reached ($daily/$dailyCap)',
          );
        }
        return true;
      }
    }
    return false;
  }

  /// Gap not elapsed yet, or a cap is used up → no interstitial now.
  static bool isInterstitialBlocked() =>
      isInterstitialTimerActive() || isInterstitialCapReached();

  static void markBannerShown() {
    _lastBannerShownTime = DateTime.now();
  }

  // ─────────────────────────────────────────────────────────────
  // App Open Ads
  // ─────────────────────────────────────────────────────────────
  /// [bypassPlacementEnable]: load even if [adLabel]'s own enable flag is off
  /// (cta_force_ad with type app_open; only show_ads / premium count).
  static Future<void> loadOpenAd(
    String adLabel, {
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
    bool bypassPlacementEnable = false,
  }) async {
    if (GetPlatform.isIOS) {
      onFailed?.call();
      return;
    }
    final connected = await isNetworkConnected();
    if (isOpenAdLoaded && openAd != null && onLoaded != null) {
      onLoaded();
      return;
    }
    if (isSubscribed() ||
        !connected ||
        !getAdShowStatus() ||
        (!bypassPlacementEnable && !ADHelper.isAdEnable(adLabel)) ||
        isBackgroundOpenAdSuppressed() ||
        isAnyFullScreenAdShowing ||
        isFullScreenAdCooldownActive() ||
        isPremiumScreenShowing ||
        isPremiumScreenCooldownActive() ||
        (Get.currentRoute == AppRoutes.paywall) ||
        isOpenAdLoaded ||
        isOpenAdLoading) {
      if (kDebugMode) {
        debugPrint(
          '🛡️ [ADService] loadOpenAd suppressed or unavailable | Label: $adLabel | Suppressed: ${isBackgroundOpenAdSuppressed()} | FullScreen: $isFullScreenAdShowing | Cooldown: ${isFullScreenAdCooldownActive()}',
        );
      }
      onFailed?.call();
      return;
    }

    final adUnitIds = ADHelper.openAppAdList(adLabel: adLabel);
    if (adUnitIds.isEmpty) {
      if (kDebugMode) {
        debugPrint(
          '🛡️ [ADService] loadOpenAd skipped: empty open_app_ad_list for $adLabel',
        );
      }
      onFailed?.call();
      return;
    }

    isOpenAdLoading = true;
    _loadOpenAdAt(
      adLabel,
      adUnitIds,
      0,
      onLoaded: onLoaded,
      onFailed: onFailed,
      bypassPlacementEnable: bypassPlacementEnable,
    );
  }

  /// Waterfall over open_app_ad_list: ID 1 fails -> ID 2 -> ... -> give up.
  static void _loadOpenAdAt(
    String adLabel,
    List<String> ids,
    int index, {
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
    bool bypassPlacementEnable = false,
  }) {
    if (index >= ids.length ||
        (!bypassPlacementEnable && !ADHelper.isAdEnable(adLabel))) {
      openAd = null;
      isOpenAdLoaded = false;
      isOpenAdLoading = false;
      onFailed?.call();
      return;
    }
    void retry() => _loadOpenAdAt(
      adLabel,
      ids,
      index + 1,
      onLoaded: onLoaded,
      onFailed: onFailed,
      bypassPlacementEnable: bypassPlacementEnable,
    );
    final adUnitId = ids[index];
    LogEventManager.trackAdRequest(
      adPlatform: 'Admob',
      adUnitId: adUnitId,
      adType: 'app_open',
    );

    AppOpenAd.load(
      adUnitId: adUnitId,
      request: ConsentService.getAdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          isOpenAdLoading = false;
          if (isSubscribed()) {
            ad.dispose();
            onFailed?.call();
            return;
          }
          if (kDebugMode) {
            debugPrint(
              '🎯 [AD LOADED] Open App Ad | Label: $adLabel | ID ${index + 1}/${ids.length}: $adUnitId',
            );
          }
          LogEventManager.trackAdMatchedRequest(
            adPlatform: 'Admob',
            adUnitId: adUnitId,
            adType: 'app_open',
            responseInfo: ad.responseInfo,
          );
          LogEventManager.logOpenAdLoad(adLabel);
          openAd = ad;
          isOpenAdLoaded = true;
          onLoaded?.call();
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) {
            debugPrint(
              '❌ [AD LOAD FAILED] Open App Ad | Label: $adLabel | ID ${index + 1}/${ids.length} | Error: ${error.message}',
            );
          }
          LogEventManager.logOpenAdFailToLoad(adLabel, error.message);
          retry();
        },
      ),
    ).catchError((_) => retry());
  }

  static void showOpenAppBackgroundAds(String adLabel) {
    if (GetPlatform.isIOS) return;
    if (isSubscribed() ||
        !getAdShowStatus() ||
        !ADHelper.isAdEnable(adLabel) ||
        !isOpenAdLoaded ||
        openAd == null ||
        openAdBlock ||
        isAnyFullScreenAdShowing ||
        isFullScreenAdCooldownActive() ||
        isOpenAdCooldownActive() ||
        isPremiumScreenShowing ||
        isPremiumScreenCooldownActive() ||
        isBackgroundOpenAdSuppressed() ||
        (Get.currentRoute == AppRoutes.paywall)) {
      if (kDebugMode) {
        debugPrint(
          '🛡️ [ADService] showOpenAppBackgroundAds skipped (Suppressed/Active Screen/Cooldown)',
        );
      }
      return;
    }

    openAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        isOpenAdShowing = true;
        isFullScreenAdShowing = true;
        markOpenAdShown();
        LogEventManager.logOpenAdShow(adLabel);
      },
      onAdDismissedFullScreenContent: (ad) {
        isOpenAdShowing = false;
        isFullScreenAdShowing = false;
        isOpenAdLoaded = false;
        openAd = null;
        markFullScreenAdDismissed();
        LogEventManager.logOpenAdClose(adLabel);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        isOpenAdShowing = false;
        isFullScreenAdShowing = false;
        isOpenAdLoaded = false;
        openAd = null;
        markFullScreenAdDismissed();
        LogEventManager.logAdShowFailed(
          adLabel: adLabel,
          adFormat: 'app_open',
          error: error.message,
        );
      },
      onAdClicked: (ad) {
        _logFullScreenAdClick(ad, adLabel, 'app_open');
        LogEventManager.logOpenAdClick(adLabel);
      },
    );

    openAd!.onPaidEvent = (ad, valueMicros, precision, currencyCode) {
      final revenue = valueMicros / 1000000.0;
      LogEventManager.logPaidAdEvent(
        revenue: revenue,
        currency: currencyCode,
        precision: precision.index,
        adUnitId: ad.adUnitId,
        adType: 'app_open',
        screenName: adLabel,
      );
    };

    openAd!.show();
  }

  // ─────────────────────────────────────────────────────────────
  // Interstitial Ads
  // ─────────────────────────────────────────────────────────────
  static DateTime? _interLoadedAt;
  // Google expires interstitials after 1 hour; showing a stale one fails.
  static const Duration _interMaxAge = Duration(minutes: 55);

  static bool _hasFreshInterstitial() {
    if (!isInterLoaded || interstitialAd == null) return false;
    final loadedAt = _interLoadedAt;
    if (loadedAt != null &&
        DateTime.now().difference(loadedAt) > _interMaxAge) {
      interstitialAd?.dispose();
      interstitialAd = null;
      isInterLoaded = false;
      _interLoadedAt = null;
      return false;
    }
    return true;
  }

  /// When true, interstitial load ignores per-placement enable flags
  /// (used by paywall_flow ads_on_close — gated only by that RC key).
  static bool _interLoadBypassPlacement = false;

  static Future<void> loadInterstitialAd({
    String adLabel = ADLabelKey.homeSectionNative,
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
    bool bypassPlacementEnable = false,
  }) async {
    if (GetPlatform.isIOS) {
      onFailed?.call();
      return;
    }
    final connected = await isNetworkConnected();
    if (isSubscribed() ||
        !connected ||
        !getAdShowStatus() ||
        (!bypassPlacementEnable && !ADHelper.isAdEnable(adLabel))) {
      onFailed?.call();
      return;
    }
    if (_hasFreshInterstitial()) {
      onLoaded?.call();
      return;
    }
    // A load is already running (e.g. the auto-reload after the previous
    // dismissal); join it instead of firing a second ad request.
    if (_isInterLoading) {
      if (bypassPlacementEnable) {
        _interLoadBypassPlacement = true;
      }
      if (onLoaded != null || onFailed != null) {
        _interLoadWaiters.add(_LoadWaiter(onLoaded, onFailed));
      }
      return;
    }

    final adUnitIds = ADHelper.interAdList();
    if (adUnitIds.isEmpty) {
      if (kDebugMode) {
        debugPrint(
          '🛡️ [ADService] loadInterstitialAd skipped: empty inter_ad_list for $adLabel',
        );
      }
      onFailed?.call();
      return;
    }

    _isInterLoading = true;
    _interLoadBypassPlacement = bypassPlacementEnable;
    if (onLoaded != null || onFailed != null) {
      _interLoadWaiters.add(_LoadWaiter(onLoaded, onFailed));
    }
    _loadInterstitialAt(adLabel, adUnitIds, 0);
  }

  /// Waterfall over inter_ad_list: ID 1 fails -> ID 2 -> ... -> give up.
  static void _loadInterstitialAt(String adLabel, List<String> ids, int index) {
    if (index >= ids.length ||
        (!_interLoadBypassPlacement && !ADHelper.isAdEnable(adLabel))) {
      _isInterLoading = false;
      _interLoadBypassPlacement = false;
      interstitialAd = null;
      isInterLoaded = false;
      _notifyWaiters(_interLoadWaiters, false);
      return;
    }
    final adUnitId = ids[index];
    LogEventManager.trackAdRequest(
      adPlatform: 'Admob',
      adUnitId: adUnitId,
      adType: 'interstitial',
    );

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: ConsentService.getAdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _isInterLoading = false;
          _interLoadBypassPlacement = false;
          if (isSubscribed()) {
            ad.dispose();
            _notifyWaiters(_interLoadWaiters, false);
            return;
          }
          if (kDebugMode) {
            debugPrint(
              '🎯 [AD LOADED] Interstitial Ad | Label: $adLabel | ID ${index + 1}/${ids.length}: $adUnitId',
            );
          }
          LogEventManager.trackAdMatchedRequest(
            adPlatform: 'Admob',
            adUnitId: adUnitId,
            adType: 'interstitial',
            responseInfo: ad.responseInfo,
          );
          LogEventManager.logInterAdLoad(adLabel);
          interstitialAd = ad;
          isInterLoaded = true;
          _interLoadedAt = DateTime.now();
          _notifyWaiters(_interLoadWaiters, true);
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) {
            debugPrint(
              '❌ [AD LOAD FAILED] Interstitial Ad | Label: $adLabel | ID ${index + 1}/${ids.length} | Error: ${error.message}',
            );
          }
          LogEventManager.logInterAdFailToLoad(adLabel, error.message);
          _loadInterstitialAt(adLabel, ids, index + 1);
        },
      ),
    ).catchError((_) => _loadInterstitialAt(adLabel, ids, index + 1));
  }

  // ─────────────────────────────────────────────────────────────
  // Ad Loading Dialog
  // ─────────────────────────────────────────────────────────────
  static bool _isAdLoadingDialogShown = false;

  static void showLoadingDialog() {
    if (_isAdLoadingDialogShown) return;
    _isAdLoadingDialogShown = true;
    Get.dialog(
      const PopScope(canPop: false, child: Center(child: AdLoadingCard())),
      barrierDismissible: false,
    );
  }

  static void dismissLoadingDialog() {
    if (_isAdLoadingDialogShown) {
      _isAdLoadingDialogShown = false;
      if (Get.isDialogOpen ?? false) {
        Get.back();
      }
    }
  }

  static void showInterstitialAd({
    String adLabel = ADLabelKey.homeSectionNative,
    VoidCallback? onDismissed,
    VoidCallback? onAdDismissed,
    bool bypassPlacementEnable = false,
  }) {
    final callback = onDismissed ?? onAdDismissed ?? () {};
    if (GetPlatform.isIOS) {
      dismissLoadingDialog();
      callback();
      return;
    }
    if (isSubscribed() ||
        !getAdShowStatus() ||
        (!bypassPlacementEnable && !ADHelper.isAdEnable(adLabel)) ||
        !isInterLoaded ||
        interstitialAd == null ||
        isAnyFullScreenAdShowing) {
      dismissLoadingDialog();
      callback();
      return;
    }

    showLoadingDialog();

    interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        dismissLoadingDialog();
        isInterShowing = true;
        isFullScreenAdShowing = true;
        _onInterstitialShownFor(adLabel);
        markInterstitialShown();
        recordInterstitialImpression();
        LogEventManager.logInterAdShow(adLabel);
      },
      onAdDismissedFullScreenContent: (ad) {
        dismissLoadingDialog();
        isInterShowing = false;
        isFullScreenAdShowing = false;
        isInterLoaded = false;
        interstitialAd = null;
        markInterstitialShown();
        if (_placementLastShown.containsKey(adLabel)) {
          _placementLastShown[adLabel] = DateTime.now();
        }
        markFullScreenAdDismissed();
        LogEventManager.logInterAdClose(adLabel);
        callback();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        dismissLoadingDialog();
        isInterShowing = false;
        isFullScreenAdShowing = false;
        isInterLoaded = false;
        interstitialAd = null;
        markFullScreenAdDismissed();
        LogEventManager.logAdShowFailed(
          adLabel: adLabel,
          adFormat: 'interstitial',
          error: error.message,
        );
        callback();
      },
      onAdClicked: (ad) {
        _logFullScreenAdClick(ad, adLabel, 'interstitial');
        LogEventManager.logInterAdClick(adLabel);
      },
    );

    interstitialAd!.onPaidEvent = (ad, valueMicros, precision, currencyCode) {
      final revenue = valueMicros / 1000000.0;
      LogEventManager.logPaidAdEvent(
        revenue: revenue,
        currency: currencyCode,
        precision: precision.index,
        adUnitId: ad.adUnitId,
        adType: 'interstitial',
        screenName: adLabel,
      );
    };

    interstitialAd!.show();
  }

  static void _logFullScreenAdClick(Ad ad, String adLabel, String adFormat) {
    LogEventManager.logAdClick(
      screenName: adLabel,
      adUnitId: ad.adUnitId,
      adPlatform: 'Admob',
      adFormat: adFormat,
      adSource:
          ad.responseInfo?.loadedAdapterResponseInfo?.adSourceName ?? 'Admob',
      network: ad.responseInfo?.mediationAdapterClassName ?? 'unknown',
    );
  }

  // ── Back / Home buttons ───────────────────────────────────────────────
  static bool _backHomeBusy = false;

  /// Back / home button tap: interstitial from back_home_button_ad when the
  /// button's `buttons` entry is enabled (its `force_ad` skips the counter
  /// and the gap), then [onProceed]. A button not listed gets no ad. Taps
  /// while one is being handled are ignored, so a double tap cannot pop two
  /// screens.
  static void showBackHomeButtonAd({
    required String buttonKey,
    required VoidCallback onProceed,
  }) {
    if (_backHomeBusy) return;
    final rule = ADHelper.backHomeButtonRule(buttonKey);
    if (rule == null || !rule.enable) {
      onProceed();
      return;
    }
    _backHomeBusy = true;
    if (kDebugMode) {
      debugPrint(
        '🎯 [ADService] back/home button | $buttonKey | '
        'force_ad=${rule.forceAd}',
      );
    }
    // Ad events of this tap (load / show / click / close / failed) carry
    // `button_key`, so Analytics shows which button the ad came from.
    LogEventManager.backHomeButtonKey = buttonKey;
    showInterstitialOnCondition(
      adLabel: ADLabelKey.backHomeButtonAd,
      forceAd: rule.forceAd,
      onProceed: () {
        LogEventManager.backHomeButtonKey = null;
        onProceed();
        Future.delayed(const Duration(milliseconds: 400), () {
          _backHomeBusy = false;
        });
      },
    );
  }

  /// [forceAd] overrides the placement's own `force_ad` when given.
  static void showInterstitialOnCondition({
    required String adLabel,
    required VoidCallback onProceed,
    bool? forceAd,
  }) {
    // Never a full-screen ad on top of another one.
    if (isAnyFullScreenAdShowing) {
      onProceed();
      return;
    }
    if (GetPlatform.isIOS ||
        isSubscribed() ||
        !getAdShowStatus() ||
        !ADHelper.isAdEnable(adLabel)) {
      onProceed();
      return;
    }

    // user_click_counter and interstitial_gap are interstitial-only rules. If
    // Remote Config switches this placement to a rewarded ad, show it directly
    // without counting the click or checking the gap.
    if (ADHelper.getAdType(adLabel).toLowerCase().contains('reward')) {
      showActionAd(adLabel: adLabel, onProceed: onProceed);
      return;
    }

    // force_ad: show on this tap, no click counter / gap / cap check.
    if (forceAd ?? ADHelper.isForceAd(adLabel)) {
      if (kDebugMode) {
        debugPrint(
          '🎯 [ADService] showInterstitialOnCondition | Label: $adLabel | '
          'force_ad=true → ShouldShowAd: true',
        );
      }
      _showInterstitialNow(adLabel: adLabel, onProceed: onProceed);
      return;
    }

    // Placement with its own is_inter_timer / user_click_counter /
    // interstitial_min_gap_seconds (e.g. home_bottom_nav_tap).
    final own = ADHelper.ownInterRules(adLabel);
    if (own != null) {
      _showInterstitialWithOwnRules(
        adLabel: adLabel,
        timerMode: own.timerMode,
        targetClicks: own.clicks,
        gapSeconds: own.gapSeconds,
        onProceed: onProceed,
      );
      return;
    }

    // Increment click counter for interstitial ad trigger
    incrementUserClickCounter();

    final bool useClickCounter =
        !RemoteConfigService.isInterTimerEnabled &&
        ADHelper.shouldUseClickCounter(adLabel);
    final int targetClicks = RemoteConfigService.userClickCounter;

    // 1. Evaluate User Click Counter Condition. ">=" (not "%") so a click that
    // was blocked by the interstitial gap still shows on the next click instead
    // of waiting for another full cycle; the counter resets when an ad shows.
    final bool isClickConditionMet =
        !useClickCounter || (targetClicks > 0 && adCounter >= targetClicks);

    // 2. Evaluate Interstitial Gap Condition (Time gap between two Interstitial Ads)
    final bool isGapElapsed = !isInterstitialTimerActive();

    // 3. Session / daily cap (interstitial_session_cap / _daily_cap).
    final bool isUnderCap = !isInterstitialCapReached();

    // 4. Click counter AND gap AND cap must all be satisfied.
    final bool shouldShowAd = isClickConditionMet && isGapElapsed && isUnderCap;

    final int elapsedSeconds = _lastInterstitialShownTime != null
        ? DateTime.now().difference(_lastInterstitialShownTime!).inSeconds
        : -1;
    final int requiredGapSeconds = RemoteConfigService.interstitialGapSeconds;

    if (kDebugMode) {
      debugPrint(
        '🎯 [ADService] showInterstitialOnCondition | Label: $adLabel | '
        'Clicks: $adCounter/$targetClicks (Met: $isClickConditionMet, useClickCounter: $useClickCounter) | '
        'Gap: ${elapsedSeconds == -1 ? "No previous ad" : "${elapsedSeconds}s"}/$requiredGapSeconds s (Met: $isGapElapsed) | '
        'ShouldShowAd: $shouldShowAd',
      );
    }

    if (shouldShowAd) {
      _showInterstitialNow(adLabel: adLabel, onProceed: onProceed);
    } else {
      // No preloading: the interstitial is requested on demand, only on the
      // tap that is actually allowed to show it.
      onProceed();
    }
  }

  // ── Per-placement interstitial rules ──────────────────────────────────
  // A placement with its own rules keeps its own click counter and its own
  // last-shown time; the global counter / gap are not used for it. The
  // session / daily caps stay shared.

  static final Map<String, int> _placementClicks = {};
  static final Map<String, DateTime> _placementLastShown = {};

  static void _showInterstitialWithOwnRules({
    required String adLabel,
    required bool timerMode,
    required int targetClicks,
    required int gapSeconds,
    required VoidCallback onProceed,
  }) {
    final clicks = (_placementClicks[adLabel] ?? 0) + 1;
    _placementClicks[adLabel] = clicks;

    // is_inter_timer true → only the gap counts (like the global rule).
    final clickMet = timerMode || (targetClicks > 0 && clicks >= targetClicks);
    final last = _placementLastShown[adLabel];
    final elapsed = last == null
        ? -1
        : DateTime.now().difference(last).inSeconds;
    final gapMet = gapSeconds <= 0 || last == null || elapsed >= gapSeconds;
    final underCap = !isInterstitialCapReached();
    final shouldShow = clickMet && gapMet && underCap;

    if (kDebugMode) {
      debugPrint(
        '🎯 [ADService] own rules | Label: $adLabel | timer=$timerMode | '
        'Clicks: $clicks/$targetClicks (Met: $clickMet) | '
        'Gap: ${elapsed == -1 ? "No previous ad" : "${elapsed}s"}/$gapSeconds s '
        '(Met: $gapMet) | Cap ok: $underCap | ShouldShowAd: $shouldShow',
      );
    }
    if (!shouldShow) {
      onProceed();
      return;
    }
    _showInterstitialNow(adLabel: adLabel, onProceed: onProceed);
  }

  /// Called when an interstitial is on screen: a placement with its own
  /// rules resets only its own counter / timer, others the global counter.
  static void _onInterstitialShownFor(String adLabel) {
    if (ADHelper.ownInterRules(adLabel) != null) {
      _placementClicks[adLabel] = 0;
      _placementLastShown[adLabel] = DateTime.now();
    } else {
      adCounter = 0;
    }
  }

  /// Loader, then the interstitial (fresh one or loaded now); onProceed
  /// after it closes, or at once if it fails to load.
  static void _showInterstitialNow({
    required String adLabel,
    required VoidCallback onProceed,
  }) {
    showLoadingDialog();
    if (_hasFreshInterstitial()) {
      showInterstitialAd(adLabel: adLabel, onDismissed: onProceed);
    } else {
      loadInterstitialAd(
        adLabel: adLabel,
        onLoaded: () {
          showInterstitialAd(adLabel: adLabel, onDismissed: onProceed);
        },
        onFailed: () {
          dismissLoadingDialog();
          onProceed();
        },
      );
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Rewarded Ads
  // ─────────────────────────────────────────────────────────────
  /// When true, rewarded load ignores per-placement enable flags
  /// (used by paywall_flow ads_on_close).
  static bool _rewardLoadBypassPlacement = false;

  static Future<void> loadRewardedAd({
    String adLabel = 'rewarded',
    VoidCallback? onLoaded,
    VoidCallback? onFailed,
    bool bypassPlacementEnable = false,
  }) async {
    if (GetPlatform.isIOS) {
      onFailed?.call();
      return;
    }
    final connected = await isNetworkConnected();
    if (isSubscribed() ||
        !connected ||
        !getAdShowStatus() ||
        (!bypassPlacementEnable && !ADHelper.isAdEnable(adLabel))) {
      onFailed?.call();
      return;
    }
    if (isRewardedLoaded && rewardedAd != null) {
      onLoaded?.call();
      return;
    }
    if (_isRewardedLoading) {
      if (onLoaded != null || onFailed != null) {
        _rewardLoadWaiters.add(_LoadWaiter(onLoaded, onFailed));
      }
      return;
    }

    final adUnitIds = ADHelper.rewardedAdList();
    if (adUnitIds.isEmpty) {
      if (kDebugMode) {
        debugPrint(
          '🛡️ [ADService] loadRewardedAd skipped: empty rewarded_ad_list for $adLabel',
        );
      }
      onFailed?.call();
      return;
    }

    _isRewardedLoading = true;
    _rewardLoadBypassPlacement = bypassPlacementEnable;
    if (onLoaded != null || onFailed != null) {
      _rewardLoadWaiters.add(_LoadWaiter(onLoaded, onFailed));
    }
    _loadRewardedAt(adLabel, adUnitIds, 0);
  }

  /// Waterfall over rewarded_ad_list: ID 1 fails -> ID 2 -> ... -> give up.
  static void _loadRewardedAt(String adLabel, List<String> ids, int index) {
    if (index >= ids.length ||
        (!_rewardLoadBypassPlacement && !ADHelper.isAdEnable(adLabel))) {
      rewardedAd = null;
      isRewardedLoaded = false;
      _isRewardedLoading = false;
      _rewardLoadBypassPlacement = false;
      _notifyWaiters(_rewardLoadWaiters, false);
      return;
    }
    final adUnitId = ids[index];
    LogEventManager.trackAdRequest(
      adPlatform: 'Admob',
      adUnitId: adUnitId,
      adType: 'rewarded',
    );

    RewardedAd.load(
      adUnitId: adUnitId,
      request: ConsentService.getAdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _isRewardedLoading = false;
          _rewardLoadBypassPlacement = false;
          if (isSubscribed()) {
            ad.dispose();
            _notifyWaiters(_rewardLoadWaiters, false);
            return;
          }
          if (kDebugMode) {
            debugPrint(
              '🎯 [AD LOADED] Rewarded Ad | Label: $adLabel | ID ${index + 1}/${ids.length}: $adUnitId',
            );
          }
          rewardedAd = ad;
          isRewardedLoaded = true;
          LogEventManager.trackAdMatchedRequest(
            adPlatform: 'Admob',
            adUnitId: adUnitId,
            adType: 'rewarded',
            responseInfo: ad.responseInfo,
          );
          LogEventManager.logRewardAdLoad(adLabel);
          _notifyWaiters(_rewardLoadWaiters, true);
        },
        onAdFailedToLoad: (error) {
          if (kDebugMode) {
            debugPrint(
              '❌ [AD LOAD FAILED] Rewarded Ad | Label: $adLabel | ID ${index + 1}/${ids.length} | Error: ${error.message}',
            );
          }
          LogEventManager.logRewardAdFailToLoad(adLabel, error.message);
          _loadRewardedAt(adLabel, ids, index + 1);
        },
      ),
    ).catchError((_) => _loadRewardedAt(adLabel, ids, index + 1));
  }

  static void showRewardedAd({
    required String adLabel,
    required OnUserEarnedRewardCallback onUserEarnedReward,
    required VoidCallback onDismissed,
  }) {
    if (GetPlatform.isIOS ||
        isSubscribed() ||
        !getAdShowStatus() ||
        !isRewardedLoaded ||
        rewardedAd == null ||
        isAnyFullScreenAdShowing) {
      dismissLoadingDialog();
      onDismissed();
      return;
    }

    showLoadingDialog();

    rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        dismissLoadingDialog();
        isFullScreenAdShowing = true;
        LogEventManager.logRewardAdShow(adLabel);
      },
      onAdClicked: (ad) {
        _logFullScreenAdClick(ad, adLabel, 'rewarded');
        LogEventManager.logRewardAdClick(adLabel);
      },
      onAdDismissedFullScreenContent: (ad) {
        dismissLoadingDialog();
        isFullScreenAdShowing = false;
        isRewardedLoaded = false;
        rewardedAd = null;
        markFullScreenAdDismissed();
        LogEventManager.logRewardAdClose(adLabel);
        onDismissed();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        dismissLoadingDialog();
        isFullScreenAdShowing = false;
        LogEventManager.logAdShowFailed(
          adLabel: adLabel,
          adFormat: 'rewarded',
          error: error.message,
        );
        isRewardedLoaded = false;
        rewardedAd = null;
        markFullScreenAdDismissed();
        onDismissed();
      },
    );

    rewardedAd!.onPaidEvent = (ad, valueMicros, precision, currencyCode) {
      final revenue = valueMicros / 1000000.0;
      LogEventManager.logPaidAdEvent(
        revenue: revenue,
        currency: currencyCode,
        precision: precision.index,
        adUnitId: ad.adUnitId,
        adType: 'rewarded',
        screenName: adLabel,
      );
    };

    rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        LogEventManager.logRewardAdEarned(adLabel);
        onUserEarnedReward(ad, reward);
      },
    );
  }

  /// `cta_force_ad` of a placement (Language Done, onboarding buttons): a
  /// full-screen ad of `cta_force_ad_type` (interstitial / rewarded /
  /// app_open / full_native), loaded on this tap with the loader, then
  /// [onProceed] once it closes.
  ///
  /// Independent of the placement's own `enable_ads` (that one only drives
  /// the screen's native ad); only `show_ads`, premium and `cta_force_ad`
  /// count. No click counter / gap / cap: it is a force ad. Never on top of
  /// another full-screen ad.
  ///
  /// [onNotShown]: runs instead of [onProceed] when no ad was shown (off,
  /// load failed, another full-screen ad on screen). Defaults to [onProceed].
  static void showCtaForceAdIfEnabled({
    required String adLabel,
    required VoidCallback onProceed,
    VoidCallback? onNotShown,
  }) {
    final notShown = onNotShown ?? onProceed;
    if (GetPlatform.isIOS ||
        isSubscribed() ||
        !getAdShowStatus() ||
        !ADHelper.isCtaForceAd(adLabel) ||
        isAnyFullScreenAdShowing) {
      notShown();
      return;
    }

    final forceType = ADHelper.getCtaForceAdType(adLabel);
    if (kDebugMode) {
      debugPrint('🎯 [ADService] cta_force_ad | $adLabel | type=$forceType');
    }

    void failed() {
      dismissLoadingDialog();
      notShown();
    }

    if (forceType.contains('native')) {
      final unitIds = adLabel.contains('onboarding')
          ? ADHelper.onboardNativeList()
          : ADHelper.splashNativeAdList();
      Get.to(
        () => SplashFullNativeAdScreen(adUnitIds: unitIds, adLabel: adLabel),
      )?.then((_) => onProceed());
      return;
    }

    showLoadingDialog();

    if (forceType.contains('app_open') ||
        forceType.contains('appopen') ||
        forceType.contains('open_app')) {
      loadOpenAd(
        adLabel,
        bypassPlacementEnable: true,
        onLoaded: () => _showOpenAdNow(
          adLabel: adLabel,
          onDone: onProceed,
          onNotShown: notShown,
        ),
        onFailed: failed,
      );
      return;
    }
    if (forceType.contains('reward')) {
      void show() => showRewardedAd(
        adLabel: adLabel,
        onUserEarnedReward: (_, _) {},
        onDismissed: onProceed,
      );
      if (isRewardedLoaded && rewardedAd != null) {
        show();
      } else {
        loadRewardedAd(
          adLabel: adLabel,
          bypassPlacementEnable: true,
          onLoaded: show,
          onFailed: failed,
        );
      }
      return;
    }
    void show() => showInterstitialAd(
      adLabel: adLabel,
      bypassPlacementEnable: true,
      onDismissed: onProceed,
    );
    if (_hasFreshInterstitial()) {
      show();
    } else {
      loadInterstitialAd(
        adLabel: adLabel,
        bypassPlacementEnable: true,
        onLoaded: show,
        onFailed: failed,
      );
    }
  }

  /// Shows the loaded app open ad for a tap / action and runs [onDone] after
  /// it closes. [onNotShown] (default [onDone]) when it cannot be shown.
  static void _showOpenAdNow({
    required String adLabel,
    required VoidCallback onDone,
    VoidCallback? onNotShown,
  }) {
    if (isSubscribed() ||
        !getAdShowStatus() ||
        !isOpenAdLoaded ||
        openAd == null ||
        isAnyFullScreenAdShowing) {
      dismissLoadingDialog();
      (onNotShown ?? onDone)();
      return;
    }
    final ad = openAd!;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        dismissLoadingDialog();
        isOpenAdShowing = true;
        isFullScreenAdShowing = true;
        markOpenAdShown();
        LogEventManager.logOpenAdShow(adLabel);
      },
      onAdDismissedFullScreenContent: (ad) {
        isOpenAdShowing = false;
        isFullScreenAdShowing = false;
        isOpenAdLoaded = false;
        openAd = null;
        ad.dispose();
        markFullScreenAdDismissed();
        LogEventManager.logOpenAdClose(adLabel);
        onDone();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        dismissLoadingDialog();
        isOpenAdShowing = false;
        isFullScreenAdShowing = false;
        isOpenAdLoaded = false;
        openAd = null;
        ad.dispose();
        markFullScreenAdDismissed();
        LogEventManager.logAdShowFailed(
          adLabel: adLabel,
          adFormat: 'app_open',
          error: error.message,
        );
        (onNotShown ?? onDone)();
      },
      onAdClicked: (ad) {
        _logFullScreenAdClick(ad, adLabel, 'app_open');
        LogEventManager.logOpenAdClick(adLabel);
      },
    );
    ad.onPaidEvent = (ad, valueMicros, precision, currencyCode) {
      LogEventManager.logPaidAdEvent(
        revenue: valueMicros / 1000000.0,
        currency: currencyCode,
        precision: precision.index,
        adUnitId: ad.adUnitId,
        adType: 'app_open',
        screenName: adLabel,
      );
    };
    ad.show();
  }

  /// Show Action Ad with full Remote Config Fallback support:
  /// Primary Ad -> (if failed) -> Fallback 1 -> (if failed) -> Fallback 2 -> ... -> Continue Application (onProceed)
  ///
  /// [ignoreInterstitialGap] — like measure_tape unlock/paywall-close ads:
  /// frequency caps do not apply when the user explicitly closed / unlocked.
  static void showActionAd({
    required String adLabel,
    required VoidCallback onProceed,
    bool ignoreInterstitialGap = false,
  }) {
    // force_ad: true on the placement → interstitial gap / caps don't apply.
    if (!ignoreInterstitialGap && ADHelper.isForceAd(adLabel)) {
      if (kDebugMode) {
        debugPrint('🎯 [ADService] $adLabel force_ad=true → no gap / cap');
      }
      ignoreInterstitialGap = true;
    }
    // Never a full-screen ad (interstitial / rewarded / app open / full
    // native) on top of another one.
    if (isAnyFullScreenAdShowing) {
      if (kDebugMode) {
        debugPrint('⏭️ [ADService] $adLabel skipped: full-screen ad on screen');
      }
      onProceed();
      return;
    }
    if (GetPlatform.isIOS ||
        isSubscribed() ||
        !getAdShowStatus() ||
        !ADHelper.isAdEnable(adLabel)) {
      if (kDebugMode) {
        debugPrint(
          '⏭️ [ADService] $adLabel skipped early: '
          'ios=${GetPlatform.isIOS} sub=${isSubscribed()} '
          'showAds=${getAdShowStatus()} enable=${ADHelper.isAdEnable(adLabel)}',
        );
      }
      onProceed();
      return;
    }

    final primaryType = ADHelper.getAdType(adLabel).toLowerCase();
    final rcDatum = RemoteConfigService.getFirebaseAdConfig().adsData?[adLabel];
    AdsLogger.config(
      placement: adLabel,
      remoteKey: RemoteConfigService.isTestMode ? 'test_ads' : 'live_ads',
      found: rcDatum != null,
      adType: primaryType,
    );
    final fallbackList = ADHelper.getFallbackAds(adLabel);

    // Interstitial actions (result save/share...) respect interstitial_gap;
    // rewarded / paywall-close unlock paths can bypass when requested.
    if (!ignoreInterstitialGap &&
        !primaryType.contains('reward') &&
        isInterstitialBlocked()) {
      if (kDebugMode) {
        debugPrint(
          '⏱️ [ADService] $adLabel skipped: interstitial gap '
          '(${RemoteConfigService.interstitialGapSeconds}s) not elapsed '
          'or interstitial cap reached',
        );
      }
      onProceed();
      return;
    }

    showLoadingDialog();

    void executeFallback(int index) {
      if (index >= fallbackList.length) {
        if (kDebugMode) {
          debugPrint(
            '[$adLabel] All fallbacks exhausted. Continuing application.',
          );
        }
        dismissLoadingDialog();
        onProceed();
        return;
      }

      final fb = fallbackList[index];
      if (fb.enable == false) {
        executeFallback(index + 1);
        return;
      }

      final fbType = (fb.adsType ?? '').toLowerCase().trim();
      if (fbType.isEmpty || fbType == primaryType) {
        executeFallback(index + 1);
        return;
      }

      if (kDebugMode) {
        debugPrint(
          '🔄 [ADService] Running Fallback ${index + 1}/${fallbackList.length} for $adLabel (Type: $fbType, Priority: ${fb.priority}, Unit: ${fb.adUnitId ?? "default"})',
        );
      }

      if (fbType.contains('reward')) {
        if (isRewardedLoaded && rewardedAd != null) {
          showRewardedAd(
            adLabel: adLabel,
            onUserEarnedReward: (ad, reward) {},
            onDismissed: onProceed,
          );
        } else {
          loadRewardedAd(
            adLabel: adLabel,
            onLoaded: () {
              showRewardedAd(
                adLabel: adLabel,
                onUserEarnedReward: (ad, reward) {},
                onDismissed: onProceed,
              );
            },
            onFailed: () => executeFallback(index + 1),
          );
        }
      } else if (fbType.contains('inter')) {
        // An interstitial fallback still has to respect interstitial_gap
        // unless this action explicitly opted out (paywall close / unlock).
        if (!ignoreInterstitialGap && isInterstitialBlocked()) {
          executeFallback(index + 1);
        } else if (_hasFreshInterstitial()) {
          showInterstitialAd(adLabel: adLabel, onDismissed: onProceed);
        } else {
          loadInterstitialAd(
            adLabel: adLabel,
            onLoaded: () {
              showInterstitialAd(adLabel: adLabel, onDismissed: onProceed);
            },
            onFailed: () => executeFallback(index + 1),
          );
        }
      } else if (fbType.contains('open')) {
        // Loader stays until the open ad is on screen; the action goes on
        // after it closes (not under it).
        loadOpenAd(
          adLabel,
          onLoaded: () => _showOpenAdNow(adLabel: adLabel, onDone: onProceed),
          onFailed: () => executeFallback(index + 1),
        );
      } else if (fbType.contains('native')) {
        dismissLoadingDialog();
        // An app open ad may have come up while the earlier types loaded:
        // never a full native on top of it.
        if (isAnyFullScreenAdShowing) {
          onProceed();
          return;
        }
        final unitIds = adLabel.contains('onboarding')
            ? ADHelper.onboardNativeList()
            : ADHelper.splashNativeAdList();
        Get.to(
          () => SplashFullNativeAdScreen(adUnitIds: unitIds, adLabel: adLabel),
        )?.then((_) => onProceed());
      } else {
        executeFallback(index + 1);
      }
    }

    if (primaryType.contains('native')) {
      dismissLoadingDialog();
      final unitIds = adLabel.contains('onboarding')
          ? ADHelper.onboardNativeList()
          : ADHelper.splashNativeAdList();
      Get.to(
        () => SplashFullNativeAdScreen(adUnitIds: unitIds, adLabel: adLabel),
      )?.then((_) => onProceed());
    } else if (primaryType.contains('reward')) {
      if (isRewardedLoaded && rewardedAd != null) {
        showRewardedAd(
          adLabel: adLabel,
          onUserEarnedReward: (ad, reward) {},
          onDismissed: onProceed,
        );
      } else {
        loadRewardedAd(
          adLabel: adLabel,
          onLoaded: () {
            showRewardedAd(
              adLabel: adLabel,
              onUserEarnedReward: (ad, reward) {},
              onDismissed: onProceed,
            );
          },
          onFailed: () => executeFallback(0),
        );
      }
    } else {
      // Interstitial Ad as Primary
      if (_hasFreshInterstitial()) {
        showInterstitialAd(adLabel: adLabel, onDismissed: onProceed);
      } else {
        loadInterstitialAd(
          adLabel: adLabel,
          onLoaded: () {
            showInterstitialAd(adLabel: adLabel, onDismissed: onProceed);
          },
          onFailed: () => executeFallback(0),
        );
      }
    }
  }

  /// Specialized helper to show ad for Action Dialog (controlled via Remote Config: reward vs interstitial)
  static void showGenerateDialogAd({required VoidCallback onProceed}) {
    showActionAd(adLabel: ADLabelKey.commonPaywallClose, onProceed: onProceed);
  }

  /// Paywall close ad — gated ONLY by `*_paywall_flow_v1_0_1` (`ads_on_close` /
  /// `ad_type`). Does NOT require `common_paywall_close` in ads JSON.
  /// Still respects global show_ads / subscribed / iOS. Skips interstitial_gap.
  static Future<void> showPaywallCloseAd({required String adType}) async {
    final done = Completer<void>();
    void proceed() {
      if (!done.isCompleted) done.complete();
    }

    if (GetPlatform.isIOS || isSubscribed() || !getAdShowStatus()) {
      if (kDebugMode) {
        debugPrint(
          '⏭️ [ADService] paywall_close skipped: '
          'ios=${GetPlatform.isIOS} sub=${isSubscribed()} '
          'showAds=${getAdShowStatus()}',
        );
      }
      proceed();
      return done.future;
    }

    const label = 'paywall_close';
    final type = adType.trim().toLowerCase();
    final resolvedType = type.contains('reward') ? 'rewarded' : 'interstitial';

    AdsLogger.config(
      placement: label,
      remoteKey: 'paywall_flow',
      found: true,
      adType: resolvedType,
    );

    if (kDebugMode) {
      debugPrint(
        '💳 [ADService] paywall_close showing type=$resolvedType '
        '(from flow ad_type=$adType)',
      );
    }

    showLoadingDialog();

    if (resolvedType == 'rewarded') {
      if (isRewardedLoaded && rewardedAd != null) {
        showRewardedAd(
          adLabel: label,
          onUserEarnedReward: (_, _) {},
          onDismissed: proceed,
        );
      } else {
        await loadRewardedAd(
          adLabel: label,
          bypassPlacementEnable: true,
          onLoaded: () {
            showRewardedAd(
              adLabel: label,
              onUserEarnedReward: (_, _) {},
              onDismissed: proceed,
            );
          },
          onFailed: () {
            dismissLoadingDialog();
            proceed();
          },
        );
      }
      return done.future;
    }

    if (_hasFreshInterstitial()) {
      showInterstitialAd(
        adLabel: label,
        bypassPlacementEnable: true,
        onDismissed: proceed,
      );
    } else {
      await loadInterstitialAd(
        adLabel: label,
        bypassPlacementEnable: true,
        onLoaded: () {
          showInterstitialAd(
            adLabel: label,
            bypassPlacementEnable: true,
            onDismissed: proceed,
          );
        },
        onFailed: () {
          dismissLoadingDialog();
          proceed();
        },
      );
    }
    return done.future;
  }
}

/// The "Loading ad..." card. Also used by screens that block taps while
/// they work (e.g. saving / regenerating on the result screen), so every
/// loader looks the same. [message] defaults to "Loading ad...".
class AdLoadingCard extends StatelessWidget {
  final String? message;

  const AdLoadingCard({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.whiteColor,
      elevation: 8,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 18.w),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22.r,
              height: 22.r,
              child: const CircularProgressIndicator(
                color: AppColors.primaryColor,
                strokeWidth: 3,
              ),
            ),
            SizedBox(width: 12.w),
            CommonText.text(
              title: message ?? AppStrings.loadingAd,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.blackColor,
            ),
          ],
        ),
      ),
    );
  }
}
