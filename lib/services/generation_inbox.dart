import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';

import '../controllers/creation/creation_controller.dart';
import '../controllers/home/home_controller.dart';
import '../data/models/creation_model.dart';
import '../routes/app_routes.dart';
import '../ui/generation/generation_ready_sheet.dart';
import '../utils/pref_service.dart';
import 'ad_service/ad_services.dart';
import 'generation_queue.dart';
import 'generation_result_opener.dart';
import 'log_event_manager.dart';

/// App side of the generation queue: saves results that finished in the
/// background to Creations (with "New"), keeps the list of running jobs
/// for the Home card, and shows the "creations are ready" sheet.
class GenerationInbox {
  GenerationInbox._();

  static const String _kProcessed = 'gen_processed_ids_v1';

  /// Jobs still being made (Home card).
  static final RxList<GenJob> activeJobs = <GenJob>[].obs;

  static bool _processing = false;
  static bool _again = false;
  static _Lifecycle? _observer;

  /// Results saved while the user was away, waiting for the sheet.
  static final List<String> _readyIds = [];
  static int _failedCount = 0;
  static Timer? _sheetTimer;
  static bool _sheetOpen = false;

  static void init() {
    if (_observer != null) return;
    _observer = _Lifecycle();
    WidgetsBinding.instance.addObserver(_observer!);
    CreationController.refreshUnseen();
  }

  // ── Processed jobs (app only) ──────────────────────────────────────────

  static Set<String> _processed() {
    try {
      final raw = PrefService.getString(_kProcessed);
      if (raw.isEmpty) return {};
      return (jsonDecode(raw) as List).map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  static void _saveProcessed(Set<String> ids) {
    final list = ids.toList();
    // Keep the newest 300.
    final trimmed = list.length > 300 ? list.sublist(list.length - 300) : list;
    PrefService.setValue(_kProcessed, jsonEncode(trimmed));
  }

  /// The app handled this job itself (generation screen).
  static void markProcessed(String jobId) {
    final ids = _processed()..add(jobId);
    _saveProcessed(ids);
  }

  // ── Running jobs ───────────────────────────────────────────────────────

  static Future<void> refreshActive() async {
    try {
      activeJobs.assignAll(await GenerationQueue.activeJobs());
    } catch (_) {}
  }

  // ── Finished jobs ──────────────────────────────────────────────────────

  /// Saves a finished result to Creations.
  static Future<CreationItemModel?> saveResult({
    required String jobId,
    required String kind,
    required String resultUrl,
    required bool isNew,
  }) {
    return CreationController.saveCreationFromUrl(
      url: resultUrl,
      type: kind == 'video' ? 'video' : (kind == 'card' ? 'card' : 'photo'),
      id: jobId,
      isAnniversary: kind == 'anniversary',
      toGallery: false,
      isNew: isNew && !GenerationResultOpener.wasShown(jobId),
    );
  }

  /// Takes every job the background service finished and not yet handled:
  /// ready ones are saved to Creations ("New"), then the sheet is shown.
  /// Jobs already logged (a done entry may be looked at more than once,
  /// e.g. when its download failed).
  static final Set<String> _loggedDone = <String>{};

  /// A job finished while the app was away and its "ready" / "failed"
  /// notification was shown.
  static void logBackgroundDone({
    required String jobId,
    required String status,
    required String kind,
    int? seconds,
  }) {
    // Once per job (the app and the service can both see it finish).
    if (!_loggedDone.add(jobId)) return;
    final params = <String, Object>{
      'status': status == 'completed' ? 'completed' : 'failed',
      'type': kind,
    };
    LogEventManager.logEvent('gen_bg_job_done', {
      ...params,
      if (seconds != null && seconds >= 0) 'seconds': seconds,
    });
    LogEventManager.logEvent('gen_notif_shown', params);
  }

  static Future<void> process() async {
    if (_processing) {
      _again = true;
      return;
    }
    _processing = true;
    try {
      do {
        _again = false;
        await _processOnce();
      } while (_again);
    } finally {
      _processing = false;
    }
  }

  static Future<void> _processOnce() async {
    try {
      final processed = _processed();
      final done = await GenerationQueue.done();
      var changed = false;

      for (final d in done) {
        if (processed.contains(d.jobId)) continue;
        // Finished by the background service (its notification was shown).
        logBackgroundDone(
          jobId: d.jobId,
          status: d.status,
          kind: d.kind,
          seconds: d.seconds,
        );
        if (d.completed && d.resultUrl.isNotEmpty) {
          final item = await saveResult(
            jobId: d.jobId,
            kind: d.kind,
            resultUrl: d.resultUrl,
            isNew: true,
          );
          // Download failed (offline): try again next time.
          if (item == null) continue;
          if (item.isNew && !_readyIds.contains(item.id)) {
            _readyIds.add(item.id);
          }
        } else {
          _failedCount++;
        }
        processed.add(d.jobId);
        await GenerationQueue.removeJob(d.jobId);
        changed = true;
      }

      if (changed) {
        _saveProcessed(processed);
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().fetchCredits();
        }
      }

      // Trim the finished list only while nobody else writes it.
      if (!await FlutterForegroundTask.isRunningService) {
        await GenerationQueue.removeDone(
          done
              .where((d) => processed.contains(d.jobId))
              .map((d) => d.jobId)
              .toSet(),
        );
      }

      await refreshActive();
      if (_readyIds.isNotEmpty || _failedCount > 0) _scheduleSheet();
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationInbox] process error: $e');
    }
  }

  // ── "Creations are ready" sheet ────────────────────────────────────────

  static void _scheduleSheet() {
    if (_sheetTimer?.isActive ?? false) return;
    var ticks = 0;
    _sheetTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      ticks++;
      if (ticks > 1800) {
        // ~30 min without a good moment: leave them in Creations.
        t.cancel();
        _readyIds.clear();
        _failedCount = 0;
        return;
      }
      if (!_canShowNow()) return;
      t.cancel();
      _showSheet();
    });
  }

  static bool _canShowNow() {
    if (_sheetOpen) return false;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return false;
    if (Get.key.currentState == null) return false;
    if (ADService.isAnyFullScreenAdShowing) return false;
    if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
      return false;
    }
    if (GenerationResultOpener.isOpening) return false;
    // Only on Home (any tab) or Creations, never over a flow.
    final route = Get.currentRoute;
    return route == AppRoutes.home || route == AppRoutes.creation;
  }

  static Future<void> _showSheet() async {
    // Opened meanwhile (notification tap, Creations): not new any more.
    final items = _readyIds
        .map(CreationController.findStored)
        .whereType<CreationItemModel>()
        .where((c) => c.isNew)
        .toList();
    final failed = _failedCount;
    _readyIds.clear();
    _failedCount = 0;
    if (items.isEmpty && failed == 0) return;

    _sheetOpen = true;
    try {
      await GenerationReadySheet.show(items: items, failedCount: failed);
    } finally {
      _sheetOpen = false;
    }
  }
}

class _Lifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      GenerationInbox.process();
    }
  }
}
