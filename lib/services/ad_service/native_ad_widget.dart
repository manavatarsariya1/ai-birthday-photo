import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shimmer/shimmer.dart';

import '../../theme/app_colors.dart';
import '../consent_service.dart';
import '../log_event_manager.dart';
import 'ad_helper.dart';
import 'ad_managers/ad_manager_native.dart';
import 'ad_services.dart';
import 'ads_logger.dart';
import 'ad_visibility_mixin.dart';

enum NativeAdVariant {
  small,
  medium,
  large,
  mediaSquare,
  exit,
  languageLargeMedia,
}

enum NativeTemplateType { small, medium }

/// Matches the host screen background for native ad card styling.
/// - [white]: white card, black text, light grey border
/// - [softPink]: #FFEFFC card, black text, light grey border
enum NativeAdSurface { white, softPink }

class NativeAdWidget extends StatefulWidget {
  const NativeAdWidget({
    super.key,
    required this.adLabel,
    this.height = 150,
    this.templateType = NativeTemplateType.small,
    this.variant,
    this.surface = NativeAdSurface.white,
    this.topSpacer,
    this.onAdLoadedStatus,
  });

  final String adLabel;
  final double height;
  final NativeTemplateType templateType;
  final NativeAdVariant? variant;
  final NativeAdSurface surface;
  final Widget? topSpacer;
  final ValueChanged<bool>? onAdLoadedStatus;

  @override
  State<NativeAdWidget> createState() => _NativeAdWidgetState();
}

class _NativeAdWidgetState extends State<NativeAdWidget>
    with AdVisibilityMixin<NativeAdWidget> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool _isFailToLoad = false;
  bool _shouldShowAd = false;
  Timer? _cooldownTimer;

  /// Bumped on refresh/dispose so a stale microtask cannot call [NativeAd.load]
  /// on an ad that was already tracked (Crashlytics: "adId already exists").
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    final isEnable = ADHelper.isAdEnable(widget.adLabel);
    _shouldShowAd = isEnable;
    _isLoading = isEnable;
    _checkAdConditions();
  }

  @override
  void didUpdateWidget(covariant NativeAdWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adLabel != widget.adLabel) {
      _loadGeneration++;
      final old = _nativeAd;
      _nativeAd = null;
      _isLoaded = false;
      _isLoading = false;
      _isFailToLoad = false;
      if (old != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          try {
            old.dispose();
          } catch (_) {}
        });
      }
      _checkAdConditions();
    }
  }

  void _safeSetState() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _cancelCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
  }

  Future<void> _checkAdConditions() async {
    _cancelCooldownTimer();
    final connected = await ADService.isNetworkConnected();
    final showStatus = ADService.getAdShowStatus();
    if (!connected || !showStatus || ADService.suppressAdsUntilHomeScreen) {
      AdsLogger.failed(
        placement: widget.adLabel,
        format: 'native',
        reason:
            'skipped: connected=$connected, showStatus=$showStatus, suppressUntilHome=${ADService.suppressAdsUntilHomeScreen}',
      );
      _shouldShowAd = false;
      _isLoading = false;
      _isFailToLoad = true;
      widget.onAdLoadedStatus?.call(false);
      _safeSetState();
      return;
    }

    final isAdEnable = ADHelper.isAdEnable(widget.adLabel);
    if (isAdEnable) {
      _shouldShowAd = true;
      final preloaded = AdManagerNative.consumePreloadedAd(widget.adLabel);
      if (preloaded != null) {
        if (kDebugMode) {
          debugPrint('🎯 [PRELOAD CONSUMED] Native Ad for ${widget.adLabel}');
        }
        _nativeAd = preloaded;
        _isLoaded = true;
        _isLoading = false;
        _isFailToLoad = false;
        AdManagerNative.registerAdClickListener(
          widget.adLabel,
          _onPreloadedAdClicked,
        );
        widget.onAdLoadedStatus?.call(true);
        LogEventManager.logNativeAdShow(widget.adLabel);
        _dispatchDedicatedAdShow();
        if (ADService.isNativeTimerModeEnabled()) {
          ADService.markNativeAdShown();
        }
        _scheduleAutoRefresh();
        _safeSetState();
        return;
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadAd();
        }
      });
    } else {
      AdsLogger.failed(
        placement: widget.adLabel,
        format: 'native',
        reason: 'ADHelper.isAdEnable(${widget.adLabel}) returned false',
      );
      _shouldShowAd = false;
      _isLoading = false;
      _isFailToLoad = true;
      widget.onAdLoadedStatus?.call(false);
      _safeSetState();
    }
  }

  void _dispatchDedicatedAdLoad() =>
      LogEventManager.logDedicatedNativeAdLoad(widget.adLabel);

  void _dispatchDedicatedAdShow() =>
      LogEventManager.logDedicatedNativeAdShow(widget.adLabel);

  void _dispatchDedicatedAdClick() =>
      LogEventManager.logDedicatedNativeAdClick(widget.adLabel);

  void _dispatchDedicatedAdFail(String error) =>
      LogEventManager.logDedicatedNativeAdFail(widget.adLabel, error);

  NativeAdVariant get _resolvedVariant {
    final layout = ADHelper.getNativeLayout(
      widget.adLabel,
    ).toLowerCase().trim();
    final remoteLayout = layout.isNotEmpty
        ? layout
        : ADHelper.getAdType(widget.adLabel).toLowerCase().trim();
    if (remoteLayout == 'large' ||
        remoteLayout == 'big' ||
        remoteLayout == 'native_large') {
      return NativeAdVariant.large;
    } else if (remoteLayout == 'languagelargemedia' ||
        remoteLayout == 'language_large_media' ||
        remoteLayout == 'large_media') {
      return NativeAdVariant.languageLargeMedia;
    } else if (remoteLayout == 'medium' || remoteLayout == 'native_medium') {
      return NativeAdVariant.medium;
    } else if (remoteLayout == 'small' ||
        remoteLayout == 'listtile' ||
        remoteLayout == 'native_small') {
      return NativeAdVariant.small;
    } else if (remoteLayout == 'mediasquare' ||
        remoteLayout == 'media_square') {
      return NativeAdVariant.mediaSquare;
    } else if (remoteLayout == 'exit') {
      return NativeAdVariant.exit;
    }
    if (widget.variant != null) {
      return widget.variant!;
    }
    return widget.templateType == NativeTemplateType.medium
        ? NativeAdVariant.medium
        : NativeAdVariant.small;
  }

  void _onPreloadedAdClicked() {
    // The click opens the browser / store, so the new ad is requested only once
    // the user is back and the ad is visible again.
    if (mounted && ADHelper.isClickAfterRefreshEnabled(widget.adLabel)) {
      _cancelAutoRefreshTimer();
      runWhenAdVisible(() => _refreshAd(0));
    }
  }

  void _refreshAd([int attemptIndex = 0]) {
    _cancelCooldownTimer();
    _cancelAutoRefreshTimer();
    if (!mounted) return;
    // Invalidate any pending load microtask before replacing the ad.
    _loadGeneration++;
    final old = _nativeAd;
    _nativeAd = null;
    _isLoaded = false;
    _isLoading = false;
    _isFailToLoad = false;
    setState(() {});
    // Dispose after AdWidget is removed from the tree (same pattern as banner).
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          old.dispose();
        } catch (_) {}
      });
    }
    _loadAd(attemptIndex);
  }

  Future<void> _loadAd([int attemptIndex = 0]) async {
    if (!mounted || _isLoaded || _nativeAd != null) return;
    // Auto-refresh / click-refresh must stop once the user goes premium or
    // the placement is disabled in Remote Config.
    if (!ADHelper.isAdEnable(widget.adLabel)) {
      _cancelAutoRefreshTimer();
      _isLoading = false;
      _isFailToLoad = true;
      widget.onAdLoadedStatus?.call(false);
      _safeSetState();
      return;
    }
    final preloaded = AdManagerNative.consumePreloadedAd(widget.adLabel);
    if (preloaded != null) {
      _nativeAd = preloaded;
      _isLoaded = true;
      _isLoading = false;
      _isFailToLoad = false;
      AdManagerNative.registerAdClickListener(
        widget.adLabel,
        _onPreloadedAdClicked,
      );
      widget.onAdLoadedStatus?.call(true);
      LogEventManager.logNativeAdShow(widget.adLabel);
      _dispatchDedicatedAdShow();
      if (ADService.isNativeTimerModeEnabled()) {
        ADService.markNativeAdShown();
      }
      _scheduleAutoRefresh();
      if (mounted) setState(() {});
      return;
    }
    _isLoading = true;
    if (mounted) {
      setState(() {});
    }
    try {
      final adIds = ADHelper.nativeAdIdsForLabel(
        widget.adLabel,
      ).where((e) => e.trim().isNotEmpty).toList();
      final adUnitId = adIds.isNotEmpty
          ? adIds[attemptIndex % adIds.length].trim()
          : ADHelper.nativeAdID(widget.adLabel).trim();

      if (adUnitId.isEmpty) {
        if (kDebugMode) {
          debugPrint(
            '🚫 [NativeAdWidget] Empty adUnitId for ${widget.adLabel}. Skipping load.',
          );
        }
        _isLoading = false;
        _isLoaded = false;
        _isFailToLoad = true;
        widget.onAdLoadedStatus?.call(false);
        _safeSetState();
        return;
      }

      final v = _resolvedVariant;
      final String factoryId;
      if (v == NativeAdVariant.mediaSquare) {
        factoryId = "nativeAdMediaSquare";
      } else if (v == NativeAdVariant.languageLargeMedia) {
        factoryId = "nativeAdLanguageLargeMedia";
      } else if (v == NativeAdVariant.large) {
        factoryId = "nativeAdMain";
      } else if (v == NativeAdVariant.medium) {
        factoryId = "nativeAd";
      } else if (v == NativeAdVariant.exit) {
        factoryId = "nativeAdExit";
      } else {
        factoryId = "listTileNativeAd";
      }
      LogEventManager.trackAdRequest(
        adPlatform: 'Admob',
        adUnitId: adUnitId,
        adType: 'native_${_resolvedVariant.name}',
      );

      final generation = ++_loadGeneration;
      _nativeAd = NativeAd(
        adUnitId: adUnitId,
        request: ConsentService.getAdRequest(),
        factoryId: factoryId,
        customOptions: {
          'surface': widget.surface == NativeAdSurface.softPink
              ? 'pink'
              : 'white',
        },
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
              adSource:
                  ad.responseInfo?.loadedAdapterResponseInfo?.adSourceName,
              network: ad.responseInfo?.mediationAdapterClassName,
            );
          },
          onAdLoaded: (ad) {
            if (generation != _loadGeneration) {
              ad.dispose();
              return;
            }
            if (!mounted || ADService.isSubscribed()) {
              ad.dispose();
              if (identical(_nativeAd, ad)) _nativeAd = null;
              if (mounted) {
                setState(() {
                  _isLoading = false;
                  _isFailToLoad = true;
                });
              }
              return;
            }
            if (kDebugMode) {
              debugPrint(
                '🎯 [AD LOADED] Native Ad | Label: ${widget.adLabel} | ID: $adUnitId',
              );
            }
            _isLoading = false;
            _isLoaded = true;
            _isFailToLoad = false;
            widget.onAdLoadedStatus?.call(true);

            LogEventManager.trackAdMatchedRequest(
              adPlatform: 'Admob',
              adUnitId: adUnitId,
              adType: 'native_${_resolvedVariant.name}',
              responseInfo: ad.responseInfo,
            );
            LogEventManager.logNativeAdLoad(widget.adLabel);
            _dispatchDedicatedAdLoad();
            // native_ad_show is logged from onAdImpression, when the ad is
            // really on screen, not when it is only loaded.

            if (ADService.isNativeTimerModeEnabled()) {
              ADService.markNativeAdShown();
            }

            _scheduleAutoRefresh();

            if (mounted) {
              setState(() {});
            }
          },
          onAdImpression: (ad) {
            LogEventManager.logNativeAdShow(widget.adLabel);
            _dispatchDedicatedAdShow();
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
            _dispatchDedicatedAdClick();

            // The click opens the browser / store, so the new ad (waterfall
            // from ID 1) is requested only once the user is back and the ad
            // is visible again.
            if (ADHelper.isClickAfterRefreshEnabled(widget.adLabel)) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                _cancelAutoRefreshTimer();
                runWhenAdVisible(() => _refreshAd(0));
              });
            }
          },
          onAdFailedToLoad: (ad, error) {
            if (generation != _loadGeneration) {
              ad.dispose();
              return;
            }
            if (kDebugMode) {
              debugPrint(
                '❌ [AD LOAD FAILED] Native Ad | Label: ${widget.adLabel} | ID: $adUnitId | Error: ${error.message}',
              );
            }
            LogEventManager.logNativeAdFailToLoad(
              widget.adLabel,
              error.message,
            );
            _dispatchDedicatedAdFail(error.message);
            ad.dispose();
            if (identical(_nativeAd, ad)) {
              _nativeAd = null;
            }

            int nextIndex = attemptIndex + 1;
            while (nextIndex < adIds.length && adIds[nextIndex] == adUnitId) {
              nextIndex++;
            }

            if (nextIndex < adIds.length && mounted) {
              _isLoading = false;
              _loadAd(nextIndex);
            } else {
              _isLoading = false;
              _isLoaded = false;
              _isFailToLoad = true;
              widget.onAdLoadedStatus?.call(false);
              if (mounted) {
                setState(() {});
              }
            }
          },
        ),
      );
      final adToLoad = _nativeAd!;
      // Capture this instance: a refresh may replace `_nativeAd` before the
      // microtask runs; never call load() twice on the same platform adId.
      Future.microtask(() {
        if (!mounted ||
            generation != _loadGeneration ||
            !identical(_nativeAd, adToLoad)) {
          return;
        }
        adToLoad.load().catchError((Object e) {
          if (kDebugMode) {
            debugPrint(
              '❌ [NativeAdWidget] load() error for ${widget.adLabel}: $e',
            );
          }
          if (!identical(_nativeAd, adToLoad) ||
              generation != _loadGeneration) {
            return null;
          }
          try {
            adToLoad.dispose();
          } catch (_) {}
          _nativeAd = null;
          _isLoading = false;
          _isLoaded = false;
          _isFailToLoad = true;
          widget.onAdLoadedStatus?.call(false);
          _safeSetState();
          return null;
        });
      });
    } catch (e) {
      _isLoading = false;
      _isFailToLoad = true;
      widget.onAdLoadedStatus?.call(false);
      if (mounted) {
        setState(() {});
      }
    }
  }

  Timer? _autoRefreshTimer;

  void _cancelAutoRefreshTimer() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    cancelAdVisibilityWait();
  }

  void _scheduleAutoRefresh() {
    _cancelAutoRefreshTimer();
    if (!ADHelper.isAutoRefreshEnabled(widget.adLabel)) return;
    final intervalSec = ADHelper.getRefreshIntervalSec(widget.adLabel);
    if (intervalSec <= 0) return;
    _autoRefreshTimer = Timer(Duration(seconds: intervalSec), () {
      if (!mounted) return;
      // Background / covered by another screen / scrolled away: hold the
      // refresh until the ad is on screen again instead of wasting a request.
      runWhenAdVisible(_refreshAd);
    });
  }

  @override
  void dispose() {
    _loadGeneration++;
    AdManagerNative.unregisterAdClickListener(widget.adLabel);
    _cancelCooldownTimer();
    _cancelAutoRefreshTimer();
    _nativeAd?.dispose();
    _nativeAd = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShowAd || _isFailToLoad) {
      return const SizedBox.shrink();
    }
    final v = _resolvedVariant;
    final double adHeight;
    final EdgeInsets adMargin;
    final double borderRadius;

    switch (v) {
      case NativeAdVariant.small:
        adHeight = 60.0;
        adMargin = const EdgeInsets.symmetric(vertical: 4);
        borderRadius = 12.0;
        break;
      case NativeAdVariant.medium:
        adHeight = 120.0;
        adMargin = const EdgeInsets.symmetric(vertical: 4);
        borderRadius = 16.0;
        break;
      case NativeAdVariant.large:
        adHeight = 260.0;
        adMargin = const EdgeInsets.symmetric(vertical: 4);
        borderRadius = 16.0;
        break;
      case NativeAdVariant.mediaSquare:
        adHeight = 202.0;
        adMargin = const EdgeInsets.symmetric(vertical: 4);
        borderRadius = 16.0;
        break;
      case NativeAdVariant.languageLargeMedia:
        adHeight = 280.0;
        adMargin = const EdgeInsets.symmetric(vertical: 4);
        borderRadius = 16.0;
        break;
      case NativeAdVariant.exit:
        adHeight = widget.height > 0 ? widget.height : 130.0;
        adMargin = EdgeInsets.zero;
        borderRadius = 16.0;
        break;
    }

    final Widget content;
    if (_isLoading) {
      content = _AdShimmer(
        variant: v,
        templateType: widget.templateType,
        height: adHeight,
        margin: adMargin,
        borderRadius: borderRadius,
        surface: widget.surface,
      );
    } else if (_isLoaded && _nativeAd != null) {
      content = Container(
        width: double.infinity,
        height: adHeight,
        margin: adMargin,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: double.infinity,
          height: adHeight,
          child: AdWidget(key: ValueKey(_nativeAd.hashCode), ad: _nativeAd!),
        ),
      );
    } else {
      return const SizedBox.shrink();
    }

    if (widget.topSpacer != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [widget.topSpacer!, content],
      );
    }
    return content;
  }
}

class _AdShimmer extends StatelessWidget {
  final NativeAdVariant? variant;
  final NativeTemplateType templateType;
  final double height;
  final EdgeInsets margin;
  final double borderRadius;
  final NativeAdSurface surface;

  const _AdShimmer({
    required this.variant,
    required this.templateType,
    required this.height,
    required this.margin,
    required this.borderRadius,
    this.surface = NativeAdSurface.white,
  });

  Color get _surfaceColor => surface == NativeAdSurface.softPink
      ? AppColors.backgroundColor
      : AppColors.whiteColor;

  bool get _isSmall => variant != null
      ? variant == NativeAdVariant.small
      : templateType == NativeTemplateType.small;
  bool get _isLanguageLargeMedia =>
      variant == NativeAdVariant.languageLargeMedia;
  bool get _isLarge => variant == NativeAdVariant.large;
  bool get _isMediaSquare => variant == NativeAdVariant.mediaSquare;
  bool get _isExit => variant == NativeAdVariant.exit;

  @override
  Widget build(BuildContext context) {
    if (_isSmall) {
      return _buildSmallShimmer(context);
    } else if (_isMediaSquare) {
      return _buildMediaSquareShimmer(context);
    } else if (_isLanguageLargeMedia) {
      return _buildLanguageLargeMediaShimmer(context);
    } else if (_isLarge) {
      return _buildLargeShimmer(context);
    } else if (_isExit) {
      return _buildExitShimmer(context);
    } else {
      return _buildMediumShimmer(context);
    }
  }

  Widget _buildLanguageLargeMediaShimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      height: height,
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 11,
                        width: 140,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 48,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExitShimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(10),
      height: height,
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 14,
                        width: 160,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 11,
                        width: 120,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              height: 44,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaSquareShimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(10),
      height: height,
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 24,
                              height: 16,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 120,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 145,
                    height: 125,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSmallShimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      height: height,
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 16,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 13,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 10,
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 85,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediumShimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      height: height,
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Square Side Icon (88x88) matching medium_native_ad.xml
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 22,
                        height: 15,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 14,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 11,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 40,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLargeShimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(8),
      height: height,
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Shimmer.fromColors(
        baseColor: AppColors.shimmerBase,
        highlightColor: AppColors.shimmerHighlight,
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 24,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              height: 14,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Container(
                        height: 11,
                        width: 140,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 48,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
