import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../constant/app_strings.dart';
import '../../services/ad_service/ad_helper.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/ad_visibility_mixin.dart';
import '../../services/ad_service/full_native_shimmer.dart';
import '../../services/consent_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_text.dart';
import '../../utils/status_bar_color.dart';

/// Full-screen splash/onboarding native fallback
class SplashFullNativeAdScreen extends StatefulWidget {
  const SplashFullNativeAdScreen({
    super.key,
    required this.adUnitIds,
    this.preloadedAd,
    this.adLabel = 'splash_full_native',
  });

  final List<String> adUnitIds;
  final NativeAd? preloadedAd;
  final String adLabel;

  /// Click handler of the screen that is showing a [preloadedAd]. A preloaded
  /// ad keeps the listener it was loaded with, so its loader forwards clicks
  /// here through [notifyPreloadedAdClicked].
  static VoidCallback? _preloadedClickHandler;

  /// Called by the loader of a [preloadedAd] from its `onAdClicked`.
  static void notifyPreloadedAdClicked() => _preloadedClickHandler?.call();

  @override
  State<SplashFullNativeAdScreen> createState() =>
      _SplashFullNativeAdScreenState();
}

class _SplashFullNativeAdScreenState extends State<SplashFullNativeAdScreen>
    with WidgetsBindingObserver, AdVisibilityMixin {
  static const String _tag = 'SplashFullNative';
  static const String _factoryId = 'splashFullNativeAd';

  /// Ad on screen.
  NativeAd? _nativeAd;

  /// Ad being requested (first load or click refresh).
  NativeAd? _pendingAd;
  bool _isLoaded = false;
  int _index = 0;
  var _closed = false;

  /// A click refresh loads the next ad in the background and keeps the
  /// current one on screen until it arrives (or keeps it if all IDs fail).
  bool _isRefreshing = false;
  bool _refreshOnResume = false;

  bool get _isOnboarding => widget.adLabel.contains('onboarding');

  @override
  void initState() {
    super.initState();
    if (GetPlatform.isIOS) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finishAllFailed());
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    // Counts as a full-screen ad: no interstitial / app open / other full
    // native may show on top of this screen.
    ADService.isFullNativeShowing = true;
    if (widget.preloadedAd != null) {
      _nativeAd = widget.preloadedAd;
      _isLoaded = true;
      SplashFullNativeAdScreen._preloadedClickHandler = _onAdClicked;
      LogEventManager.logNativeAdShow(widget.adLabel);
      if (!_isOnboarding) {
        LogEventManager.logSplashFullNativeAdShow();
      }
    } else {
      _loadNext();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (ADService.isFullNativeShowing) {
      ADService.isFullNativeShowing = false;
      // Same 5 s cooldown as after any full-screen ad (no app open right
      // after closing it).
      ADService.markFullScreenAdDismissed();
    }
    if (SplashFullNativeAdScreen._preloadedClickHandler == _onAdClicked) {
      SplashFullNativeAdScreen._preloadedClickHandler = null;
    }
    _pendingAd?.dispose();
    _nativeAd?.dispose();
    super.dispose();
  }

  // The click opens the browser / store, so the next ad is requested only once
  // the user is back and this screen is visible again (same rule as
  // NativeAdWidget), keeping the show rate clean.
  void _onAdClicked() {
    if (_closed || !mounted) return;
    if (!ADHelper.isClickAfterRefreshEnabled(widget.adLabel)) return;
    _refreshOnResume = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _refreshOnResume) {
      _refreshOnResume = false;
      runWhenAdVisible(_refreshAfterClick);
    }
  }

  void _refreshAfterClick() {
    if (_closed ||
        !mounted ||
        _isRefreshing ||
        ADService.isSubscribed() ||
        !ADService.getAdShowStatus()) {
      return;
    }
    if (kDebugMode) {
      debugPrint('[$_tag] Click refresh -> loading next native');
    }
    _isRefreshing = true;
    _index = 0;
    _loadNext();
  }

  void _finishSuccess() {
    if (_closed) return;
    _closed = true;
    cancelAdVisibilityWait();
    LogEventManager.logNativeAdClose(widget.adLabel);
    if (!_isOnboarding) {
      LogEventManager.logSplashFullNativeAdClose();
    }
    Get.back(result: true);
  }

  void _finishAllFailed() {
    if (_closed) return;
    _closed = true;
    Get.back(result: false);
  }

  void _loadNext() {
    if (_closed || !mounted) return;
    if (_index >= widget.adUnitIds.length) {
      if (_isRefreshing) {
        // Keep showing the current ad.
        _isRefreshing = false;
        return;
      }
      _finishAllFailed();
      return;
    }

    final adUnitId = widget.adUnitIds[_index];

    if (!_isRefreshing) {
      setState(() {
        _isLoaded = false;
      });
      _nativeAd?.dispose();
      _nativeAd = null;
    }

    var settled = false;
    void settleFailAndAdvance() {
      if (settled || _closed) return;
      settled = true;
      _index++;
      _loadNext();
    }

    if (kDebugMode) {
      debugPrint('[$_tag] Loading native index=$_index id=$adUnitId');
    }

    LogEventManager.trackAdRequest(
      adPlatform: 'Admob',
      adUnitId: adUnitId,
      adType: 'native',
    );

    final ad = NativeAd(
      adUnitId: adUnitId,
      factoryId: _factoryId,
      request: ConsentService.getAdRequest(),
      customOptions: const {'surface': 'pink'},
      listener: NativeAdListener(
        onPaidEvent: (ad, valueMicros, precision, currencyCode) {
          final revenue = valueMicros / 1000000.0;
          LogEventManager.logPaidAdEvent(
            screenName: widget.adLabel,
            revenue: revenue,
            precision: precision.index,
            adUnitId: adUnitId,
            adType: 'native',
            currency: currencyCode,
            adSource: ad.responseInfo?.loadedAdapterResponseInfo?.adSourceName,
            network: ad.responseInfo?.mediationAdapterClassName,
          );
        },
        onAdLoaded: (ad) {
          if (settled || _closed || !mounted) {
            if (identical(_pendingAd, ad)) _pendingAd = null;
            ad.dispose();
            return;
          }
          settled = true;
          if (kDebugMode) {
            debugPrint('[$_tag] Native loaded index=$_index');
          }

          LogEventManager.trackAdMatchedRequest(
            adPlatform: 'Admob',
            adUnitId: adUnitId,
            adType: 'native',
            responseInfo: ad.responseInfo,
          );
          LogEventManager.logNativeAdLoad(widget.adLabel);
          LogEventManager.logNativeAdShow(widget.adLabel);
          if (!_isOnboarding) {
            LogEventManager.logSplashFullNativeAdLoad();
            LogEventManager.logSplashFullNativeAdShow();
          }

          final old = _nativeAd;
          _pendingAd = null;
          _isRefreshing = false;
          setState(() {
            _nativeAd = ad as NativeAd;
            _isLoaded = true;
          });
          // Dispose the replaced ad after its AdWidget leaves the tree.
          if (old != null && !identical(old, ad)) {
            if (SplashFullNativeAdScreen._preloadedClickHandler ==
                _onAdClicked) {
              SplashFullNativeAdScreen._preloadedClickHandler = null;
            }
            WidgetsBinding.instance.addPostFrameCallback((_) {
              try {
                old.dispose();
              } catch (_) {}
            });
          }
        },
        onAdClicked: (ad) {
          LogEventManager.logAdClick(
            screenName: widget.adLabel,
            adUnitId: adUnitId,
            adPlatform: 'Admob',
            adFormat: 'native',
            adSource:
                ad.responseInfo?.loadedAdapterResponseInfo?.adSourceName ??
                'Admob',
            network: ad.responseInfo?.mediationAdapterClassName ?? 'unknown',
          );
          LogEventManager.logNativeAdClick(widget.adLabel);
          if (!_isOnboarding) {
            LogEventManager.logSplashFullNativeAdClick();
          }
          _onAdClicked();
        },
        onAdFailedToLoad: (ad, error) {
          if (kDebugMode) {
            debugPrint('[$_tag] Native fail index=$_index: ${error.message}');
          }
          LogEventManager.logNativeAdFailToLoad(widget.adLabel, error.message);
          if (!_isOnboarding) {
            LogEventManager.logSplashFullNativeAdFailToLoad(error.message);
          }
          if (identical(_pendingAd, ad)) _pendingAd = null;
          ad.dispose();
          settleFailAndAdvance();
        },
      ),
    );

    _pendingAd = ad;
    ad.load();
  }

  @override
  Widget build(BuildContext context) {
    return StatusBarColor(
      color: AppColors.backgroundColor,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          _finishSuccess();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (details) {
            if (details.primaryVelocity != null &&
                details.primaryVelocity!.abs() > 100) {
              if (_isLoaded) {
                _finishSuccess();
              }
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.backgroundColor,
            body: SafeArea(
              // Loading: one shimmer for the whole screen (AD + Continue,
              // media box, icon + text + sub text, CTA button).
              child: !_isLoaded || _nativeAd == null
                  ? const FullNativeLoadingShimmer()
                  : Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 10.h,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryColor,
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                child: CommonText.text(
                                  title: AppStrings.ad,
                                  color: AppColors.whiteColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: _finishSuccess,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18.w,
                                    vertical: 8.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.primaryButtonGradient,
                                    borderRadius: BorderRadius.circular(22.r),
                                  ),
                                  child: CommonText.text(
                                    title: AppStrings.continueText,
                                    color: AppColors.whiteColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
                            child: AdWidget(
                              key: ObjectKey(_nativeAd),
                              ad: _nativeAd!,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
