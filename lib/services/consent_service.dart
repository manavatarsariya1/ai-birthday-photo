import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_service/ad_services.dart';
import 'app_tracking_service.dart';

/// Google UMP consent — same flow as measure_tape [UserConsentService].
/// No ad may load until [handleGDPR] / [gather] finishes.
class ConsentService {
  ConsentService._();

  static bool _canRequestAds = false;
  static bool _isConsentHandled = false;
  static bool _useNonPersonalizedAds = false;
  static bool _privacyOptionsRequired = false;
  static Future<void>? _gdprInFlight;

  static bool _isMobileAdsInitialized = false;
  static Future<void>? _mobileAdsInitFuture;

  /// Request App Tracking Transparency (ATT) authorization on iOS.
  static Future<TrackingStatus> requestATT() async {
    return await AppTrackingService.requestTrackingPermission();
  }

  /// True after consent gather when UMP allows ad requests.
  static bool canRequestAds() {
    return _canRequestAds && _isConsentHandled;
  }

  static bool shouldUseNonPersonalizedAds() => _useNonPersonalizedAds;

  static bool get privacyOptionsRequired => _privacyOptionsRequired;

  /// Initialize Mobile Ads SDK (call AFTER [handleGDPR]).
  static Future<void> initializeMobileAds() async {
    if (GetPlatform.isIOS) return;
    if (_isMobileAdsInitialized) return;
    if (_mobileAdsInitFuture != null) {
      await _mobileAdsInitFuture!;
      return;
    }
    _mobileAdsInitFuture = _initMobileAdsInternal();
    try {
      await _mobileAdsInitFuture!;
    } finally {
      _mobileAdsInitFuture = null;
    }
  }

  static Future<void> _initMobileAdsInternal() async {
    if (_isMobileAdsInitialized) return;
    try {
      // Also starts the mediation adapters (Meta Audience Network via
      // gma_mediation_meta); ad sources are set up in AdMob → Mediation.
      final status = await MobileAds.instance.initialize();
      _isMobileAdsInitialized = true;
      ADService.isSdkInitialized = true;
      if (kDebugMode) {
        debugPrint('[ConsentService] MobileAds initialized successfully');
        status.adapterStatuses.forEach((name, adapter) {
          debugPrint(
            '[ConsentService] adapter $name: ${adapter.state.name} '
            '(${adapter.latency}s) ${adapter.description}',
          );
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ConsentService] Error initializing MobileAds: $e');
      }
    }
  }

  /// Alias matching measure_tape naming.
  static Future<void> gather() => handleGDPR();

  /// Splash: consent form when required (EEA / related), then record ad permission.
  /// Does NOT initialize Mobile Ads — call [initializeMobileAds] after this.
  static Future<void> handleGDPR() async {
    if (GetPlatform.isIOS) {
      _canRequestAds = false;
      _isConsentHandled = true;
      return;
    }
    if (_isConsentHandled) {
      if (kDebugMode) {
        debugPrint('[ConsentService] Consent already handled, skipping');
      }
      return;
    }
    if (_gdprInFlight != null) {
      await _gdprInFlight;
      return;
    }

    _gdprInFlight = _gatherInternal();
    try {
      await _gdprInFlight;
    } finally {
      _gdprInFlight = null;
    }
  }

  /// measure_tape-style gather: update → show form if required → canRequestAds().
  static Future<void> _gatherInternal() async {
    try {
      await _requestUpdate().timeout(const Duration(seconds: 12));

      final dismissed = Completer<void>();
      await ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null && kDebugMode) {
          debugPrint(
            '[ConsentService] form error ${error.errorCode}: ${error.message}',
          );
        }
        if (!dismissed.isCompleted) dismissed.complete();
      });
      if (!dismissed.isCompleted) dismissed.complete();
      await dismissed.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          if (kDebugMode) {
            debugPrint(
              '[ConsentService] form wait timeout — unblocking splash',
            );
          }
        },
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ConsentService] gather failed: $e');
      }
    }

    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
      final privacy = await ConsentInformation.instance
          .getPrivacyOptionsRequirementStatus();
      _privacyOptionsRequired =
          privacy == PrivacyOptionsRequirementStatus.required;

      final status = await ConsentInformation.instance.getConsentStatus();
      // Personalized when obtained or not required; otherwise NPA if ads allowed.
      _useNonPersonalizedAds =
          _canRequestAds &&
          status != ConsentStatus.obtained &&
          status != ConsentStatus.notRequired;

      if (kDebugMode) {
        debugPrint(
          '[ConsentService] canRequestAds=$_canRequestAds '
          'status=$status npa=$_useNonPersonalizedAds '
          'privacyOptions=$_privacyOptionsRequired',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[ConsentService] status failed: $e');
      }
      _canRequestAds = false;
      _useNonPersonalizedAds = false;
    }

    _isConsentHandled = true;
  }

  static Future<void> _requestUpdate() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        if (kDebugMode) {
          debugPrint('[ConsentService] Consent info update successful');
        }
        if (!done.isCompleted) done.complete();
      },
      (FormError error) {
        if (kDebugMode) {
          debugPrint(
            '[ConsentService] update failed ${error.errorCode}: ${error.message}',
          );
        }
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future;
  }

  /// Settings: reopen privacy options form when required.
  static Future<void> showPrivacyOptions() {
    final done = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null && kDebugMode) {
        debugPrint(
          '[ConsentService] privacy options ${error.errorCode}: ${error.message}',
        );
      }
      if (!done.isCompleted) done.complete();
    });
    return done.future;
  }

  static AdRequest getAdRequest() {
    if (_useNonPersonalizedAds) {
      return const AdRequest(extras: {'npa': '1'});
    }
    return const AdRequest();
  }
}
