import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../controllers/creation/creation_controller.dart';
import '../routes/app_routes.dart';
import '../ui/result/result_screen.dart';
import 'ad_service/ad_services.dart';
import 'generation_notification.dart';
import 'log_event_manager.dart';
import '../utils/media_type_sniffer.dart';

/// Opens the result screen when the user taps a "creation ready"
/// notification (app in background or killed).
class GenerationResultOpener {
  GenerationResultOpener._();

  /// Jobs whose result screen is already open (or was opened) — a tap on
  /// their notification just brings the app up.
  static final Set<String> _shownJobs = <String>{};

  static String? _pendingPayload;
  static Timer? _waitTimer;

  static void markShown(String jobId) {
    if (jobId.isEmpty) return;
    _shownJobs.add(jobId);
    // Saved to Creations already: not "New" any more.
    CreationController.markSeen(jobId);
  }

  static bool wasShown(String jobId) => _shownJobs.contains(jobId);

  /// A tapped notification is waiting to open its result.
  static bool get isOpening => _pendingPayload != null;

  /// Called with the notification payload on tap (warm or cold start).
  static void handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      final data = jsonDecode(payload);
      if (data is! Map || data['type'] != GenerationNotification.payloadType) {
        return;
      }
      LogEventManager.logEvent('gen_notif_tap', {
        'status': data['status'] == 'completed' ? 'completed' : 'failed',
        'type': GenerationNotification.normalizeKind(
          data['kind']?.toString() ?? '',
        ),
      });
      // Failed: tapping just opens the app.
      if (data['status'] != 'completed') return;
      final jobId = data['jobId']?.toString() ?? '';
      final url = data['resultUrl']?.toString() ?? '';
      if (url.isEmpty || _shownJobs.contains(jobId)) return;
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationResultOpener] bad payload: $e');
      return;
    }
    _pendingPayload = payload;
    _waitAndOpen();
  }

  /// Waits until the app is on a normal screen (splash / onboarding /
  /// paywall / generation / full-screen ad finished), then opens.
  static void _waitAndOpen() {
    _waitTimer?.cancel();
    var ticks = 0;
    _waitTimer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      ticks++;
      if (ticks > 240) {
        // ~2 min: give up.
        t.cancel();
        _pendingPayload = null;
        return;
      }
      if (!_canOpenNow()) return;
      t.cancel();
      final payload = _pendingPayload;
      _pendingPayload = null;
      if (payload != null) _open(payload);
    });
  }

  static bool _canOpenNow() {
    if (Get.key.currentState == null) return false;
    if (ADService.isAnyFullScreenAdShowing) return false;
    final route = Get.currentRoute;
    if (route.isEmpty) return false;
    const blocked = [
      AppRoutes.splash,
      AppRoutes.language,
      AppRoutes.onboarding,
      AppRoutes.paywall,
      AppRoutes.uninstallRetention,
      AppRoutes.uninstallReason,
      AppRoutes.uninstallThankYou,
    ];
    if (blocked.contains(route)) return false;
    if (route.contains('GenerationScreen')) return false;
    return true;
  }

  static void _open(String payload) {
    try {
      final data = jsonDecode(payload) as Map;
      final jobId = data['jobId']?.toString() ?? '';
      final url = data['resultUrl']?.toString() ?? '';
      if (url.isEmpty || _shownJobs.contains(jobId)) return;
      final kind = GenerationNotification.normalizeKind(
        data['kind']?.toString() ?? '',
      );
      final imagePath = data['imagePath']?.toString() ?? '';
      markShown(jobId);
      Get.to(
        () => ResultScreen(
          beforeImage: File(imagePath),
          // A video URL is a video, whichever flow started it.
          isVideo: kind == 'video' || MediaTypeSniffer.isVideoUrl(url),
          isCard: kind == 'card',
          isAnniversary: kind == 'anniversary',
          resultUrl: url,
          jobId: jobId,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationResultOpener] open error: $e');
    }
  }
}
