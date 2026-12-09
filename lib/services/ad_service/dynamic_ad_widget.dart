import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'ad_helper.dart';
import 'ad_services.dart';
import 'ads_logger.dart';
import 'banner_ad_widget.dart';
import 'native_ad_widget.dart';
export 'native_ad_widget.dart' show NativeAdSurface, NativeAdVariant;
import '../remote_config_service.dart';

/// Dynamic Ad Widget that automatically loads a Banner Ad or Native Ad
/// based on the `adsType` configured in Firebase Remote Config for [adLabel].
class DynamicAdWidget extends StatelessWidget {
  const DynamicAdWidget({
    super.key,
    required this.adLabel,
    this.nativeVariant,
    this.nativeHeight,
    this.nativeSurface = NativeAdSurface.white,
    this.onAdLoadedStatus,
  });

  final String adLabel;
  final NativeAdVariant? nativeVariant;
  final double? nativeHeight;
  final NativeAdSurface nativeSurface;
  final ValueChanged<bool>? onAdLoadedStatus;

  double _resolvedNativeHeight(String adType) {
    if (nativeHeight != null) return nativeHeight!;
    if (adType.contains('large')) return 260;
    if (adType.contains('medium')) return 120;
    return 60;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isSubscribed = ADService.isSubscribed();
      if (isSubscribed || !ADService.getAdShowStatus()) {
        return const SizedBox.shrink();
      }

      final adType = ADHelper.getAdType(adLabel).toLowerCase();
      final rc = RemoteConfigService.getFirebaseAdConfig();
      final datum = rc.adsData?[adLabel];
      AdsLogger.config(
        placement: adLabel,
        remoteKey: RemoteConfigService.isTestMode ? 'test_ads' : 'live_ads',
        found: datum != null,
        adType: adType,
      );

      if (adType.contains('banner')) {
        return BannerAdWidget(adLabel: adLabel);
      }

      return NativeAdWidget(
        adLabel: adLabel,
        variant: nativeVariant,
        surface: nativeSurface,
        height: _resolvedNativeHeight(adType),
        onAdLoadedStatus: onAdLoadedStatus,
      );
    });
  }
}
