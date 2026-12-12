import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'ad_services.dart';

/// System back (gesture / hardware button) for a screen whose back button
/// shows the back_home_button_ad interstitial: the same [buttonKey] is used,
/// so the gesture cannot skip the ad. [onBack] runs after the ad (default:
/// pop this screen).
class BackAdPopScope extends StatelessWidget {
  const BackAdPopScope({
    super.key,
    required this.buttonKey,
    required this.child,
    this.onBack,
    this.onPopped,
  });

  final String buttonKey;
  final Widget child;
  final VoidCallback? onBack;

  /// Called once the route has really been popped.
  final VoidCallback? onPopped;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          onPopped?.call();
          return;
        }
        ADService.showBackHomeButtonAd(
          buttonKey: buttonKey,
          onProceed: onBack ?? () => Get.back(),
        );
      },
      child: child,
    );
  }
}
