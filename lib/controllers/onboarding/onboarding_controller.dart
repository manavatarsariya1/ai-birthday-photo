import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../data/models/onboarding_page_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/log_event_manager.dart';
import '../../services/paywall_flow_service.dart';
import '../../utils/pref_service.dart';

class OnboardingController extends GetxController {
  final PageController pageController = PageController();
  final RxInt currentIndex = 0.obs;
  int _lastIndex = 0;
  bool _isNavigatingFromNext = false;

  List<OnboardingPageModel> get pages => [
    OnboardingPageModel(
      imagePath: AppAssets.onboarding1,
      titlePrefix: AppStrings.onboarding1TitlePrefix,
      titleHighlight: AppStrings.onboarding1TitleHighlight,
      titleSuffix: AppStrings.onboarding1TitleSuffix,
      description: AppStrings.onboarding1Desc,
    ),
    OnboardingPageModel(
      imagePath: AppAssets.onboarding2,
      titlePrefix: AppStrings.onboarding2TitlePrefix,
      titleHighlight: AppStrings.onboarding2TitleHighlight,
      titleSuffix: AppStrings.onboarding2TitleSuffix,
      description: AppStrings.onboarding2Desc,
    ),
    OnboardingPageModel(
      imagePath: AppAssets.onboarding3,
      titlePrefix: AppStrings.onboarding3TitlePrefix,
      titleHighlight: AppStrings.onboarding3TitleHighlight,
      description: AppStrings.onboarding3Desc,
    ),
  ];

  void onPageChanged(int index) {
    final prevIndex = _lastIndex;
    _lastIndex = index;
    currentIndex.value = index;
    LogEventManager.logEvent('onboarding_${index + 1}_view');

    if (!_isNavigatingFromNext && index > prevIndex) {
      final swipeAdLabel = prevIndex == 0
          ? ADLabelKey.onboarding1NextPage
          : ADLabelKey.onboarding2NextPage;
      ADService.showActionAd(adLabel: swipeAdLabel, onProceed: () {});
    }
    _isNavigatingFromNext = false;
  }

  Future<void> onNextTap() async {
    final idx = currentIndex.value;
    LogEventManager.logEvent('onboarding_${idx + 1}_next_click');
    if (idx < pages.length - 1) {
      final nextAdLabel = idx == 0
          ? ADLabelKey.onboarding1NextPage
          : ADLabelKey.onboarding2NextPage;
      _isNavigatingFromNext = true;
      void goNext() {
        pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }

      // One ad per tap: the page's cta_force_ad first (onboarding_1 /
      // onboarding_2, independent of its enable_ads); only when it does not
      // show, the next_page full native. Each has its own switch.
      ADService.showCtaForceAdIfEnabled(
        adLabel: idx == 0 ? ADLabelKey.onboarding1 : ADLabelKey.onboarding2,
        onProceed: goNext,
        onNotShown: () =>
            ADService.showActionAd(adLabel: nextAdLabel, onProceed: goNext),
      );
    } else {
      ADService.showCtaForceAdIfEnabled(
        adLabel: ADLabelKey.onboarding3,
        onProceed: () async {
          await PrefService.setValue(PrefService.isIntroDone, true);
          await PaywallFlowService.openAfterOnboarding();
        },
      );
    }
  }

  void onBackTap() {
    final idx = currentIndex.value;
    LogEventManager.logBackClick(AnalyticsScreen.onboardingPage(idx + 1));
    if (idx > 0) {
      pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> onSkipTap() async {
    final idx = currentIndex.value;
    LogEventManager.logEvent('onboarding_${idx + 1}_skip_click');
    await PrefService.setValue(PrefService.isIntroDone, true);
    await PaywallFlowService.openAfterOnboarding();
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
