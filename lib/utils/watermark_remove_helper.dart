import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../constant/app_strings.dart';
import '../services/ad_service/ad_helper.dart';
import '../services/ad_service/ad_label_key.dart';
import '../services/ad_service/ad_services.dart';
import '../services/log_event_manager.dart';
import '../services/paywall_flow_service.dart';
import '../services/remote_config_service.dart';
import 'common_unlock_dialog.dart';
import 'pref_service.dart';

/// Watermark remove flow driven by `ads_data.remove_watermark`:
/// - enable_ads_first_time / enable_ads_returning gate rewarded unlock
/// - show_unlock_dialog true → unlock dialog; false → paywall
/// - both enables false → paywall even if show_unlock_dialog is true
class WatermarkRemoveHelper {
  WatermarkRemoveHelper._();

  static const String _placement = ADLabelKey.removeWatermark;

  static bool get _isRewardedUnlockAllowed {
    if (ADService.isSubscribed()) return true;
    if (GetPlatform.isIOS) return false;
    if (!ADService.getAdShowStatus()) return false;
    return ADHelper.isAdEnable(_placement);
  }

  static bool get _shouldShowUnlockDialog {
    final datum =
        RemoteConfigService.getFirebaseAdConfig().adsData?[_placement];
    return datum?.showUnlockDialog ?? true;
  }

  /// Call from watermark / cross tap.
  static void handleTap({required VoidCallback onRemoved}) {
    if (ADService.isSubscribed()) {
      onRemoved();
      return;
    }

    final adsAllowed = _isRewardedUnlockAllowed;
    final showDialog = _shouldShowUnlockDialog;

    if (kDebugMode) {
      debugPrint(
        '💧 [Watermark] tap adsAllowed=$adsAllowed '
        'showUnlockDialog=$showDialog '
        'firstTime=${PrefService.isFirstTimeAdUser}',
      );
    }

    // Placement off for this user (or global ads off) → paywall.
    // show_unlock_dialog false → paywall.
    // both enables false + dialog true → still paywall (adsAllowed false).
    if (!adsAllowed || !showDialog) {
      PaywallFlowService.openInApp();
      return;
    }

    LogEventManager.logRemoveWatermarkSheetShow();
    CommonUnlockDialog.show(
      title: AppStrings.removeWatermark,
      subtitle: AppStrings.removeWatermarkDesc,
      buttonTitle: '${AppStrings.removeWatermark} (Ad)',
      onPrimaryTap: () {
        LogEventManager.logRemoveWatermarkSheetAdClick();
        _showRewardedThenRemove(onRemoved);
      },
      onUpgradeTap: () {
        LogEventManager.logRemoveWatermarkSheetPremiumClick();
        PaywallFlowService.openInApp();
      },
    );
  }

  static void _showRewardedThenRemove(VoidCallback onRemoved) {
    var earned = false;

    void unlockIfEarned() {
      if (earned) onRemoved();
    }

    ADService.showLoadingDialog();

    if (ADService.isRewardedLoaded && ADService.rewardedAd != null) {
      ADService.showRewardedAd(
        adLabel: _placement,
        onUserEarnedReward: (_, _) {
          earned = true;
        },
        onDismissed: unlockIfEarned,
      );
      return;
    }

    ADService.loadRewardedAd(
      adLabel: _placement,
      onLoaded: () {
        ADService.showRewardedAd(
          adLabel: _placement,
          onUserEarnedReward: (_, _) {
            earned = true;
          },
          onDismissed: unlockIfEarned,
        );
      },
      onFailed: () {
        ADService.dismissLoadingDialog();
        if (kDebugMode) {
          debugPrint('💧 [Watermark] rewarded failed → paywall');
        }
        PaywallFlowService.openInApp();
      },
    );
  }
}
