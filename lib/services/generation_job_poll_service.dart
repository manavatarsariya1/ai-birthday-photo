import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../constant/app_constant.dart';
import '../utils/pref_service.dart';
import 'generation_inbox.dart';
import 'generation_notification.dart';
import 'generation_progress.dart';
import 'generation_queue.dart';
import 'notification_service.dart';

/// Top-level entry used by [FlutterForegroundTask.startService].
@pragma('vm:entry-point')
void generationJobPollCallback() {
  FlutterForegroundTask.setTaskHandler(GenerationJobPollTaskHandler());
}

/// Keeps every started generation (a queue — several can run at once)
/// polled by an Android foreground service, also after the app is closed
/// (within OS limits). The backend only fetches the result from the AI
/// provider when it is polled, so this is what finishes the jobs.
class GenerationJobPollService {
  GenerationJobPollService._();

  static const int _serviceId = 2601;

  /// The backend is fine with a poll every 4 s.
  /// Notification refresh (smooth %). The server is still asked only every
  /// [_serverPollMs].
  static const int _pollMs = 2000;
  static const int _serverPollMs = 4000;

  static bool _initialized = false;
  static bool _listening = false;

  static Future<void> init() async {
    if (_initialized) return;
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'generation_job_poll',
        channelName: 'Generation Progress',
        channelDescription:
            'Keeps polling while your birthday creation finishes.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(_pollMs),
        // Avoid Android 15 BOOT_COMPLETED + dataSync restrictions.
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
    _initialized = true;
  }

  static void _ensureListener() {
    if (_listening) return;
    FlutterForegroundTask.addTaskDataCallback(_onTaskData);
    _listening = true;
  }

  static void _onTaskData(Object data) {
    if (data is! Map) return;
    final event = data['event']?.toString();
    if (event == 'terminal') {
      // A job ended in the background: save it to Creations, credits.
      GenerationInbox.process();
    } else if (event == 'active') {
      GenerationInbox.refreshActive();
    }
  }

  /// Adds a started job to the queue and makes sure the service polls it.
  static Future<void> start({
    required String jobId,
    bool isVideo = false,
    bool isCard = false,
    String imagePath = '',
    String endpoint = '',

    /// `photo`, `video`, `card` or `anniversary` — picks the texts.
    String kind = '',

    /// Template / design name, shown in the notifications.
    String templateName = '',
  }) async {
    if (jobId.isEmpty) return;
    await init();
    _ensureListener();

    final k = GenerationNotification.normalizeKind(
      kind.isNotEmpty
          ? kind
          : (isCard ? 'card' : (isVideo ? 'video' : 'photo')),
    );

    await GenerationQueue.addJob(
      GenJob(
        jobId: jobId,
        kind: k,
        imagePath: imagePath,
        startedAt: DateTime.now(),
        runTitle: GenerationNotification.runningTitle(k, name: templateName),
        runBody: GenerationNotification.runningBody,
        readyTitle: GenerationNotification.readyTitle(k, name: templateName),
        readyBody: GenerationNotification.readyBody,
        failTitle: GenerationNotification.failTitle,
        failBody: GenerationNotification.failBody,
        templateName: templateName.trim(),
        thumbPath: await _makeThumb(imagePath, jobId),
      ),
    );
    await GenerationQueue.saveManyTitle(
      GenerationNotification.manyTitleTemplate,
    );

    final permission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    await _ensureRunning();
    unawaited(GenerationInbox.refreshActive());

    // The service may have been stopping (queue looked empty) just as
    // this job was added: check again shortly.
    Future.delayed(const Duration(seconds: 6), _ensureRunning);
  }

  /// Small copy of the user's photo for the notification picture (a
  /// full photo is too big to send to a notification).
  static Future<String> _makeThumb(String imagePath, String jobId) async {
    try {
      if (imagePath.isEmpty) return '';
      final file = File(imagePath);
      if (!file.existsSync()) return '';
      final codec = await ui.instantiateImageCodec(
        await file.readAsBytes(),
        targetWidth: 192,
      );
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      frame.image.dispose();
      codec.dispose();
      if (data == null) return '';
      final dir = await getTemporaryDirectory();
      final safeId = jobId.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final out = File('${dir.path}/gen_thumb_$safeId.png');
      await out.writeAsBytes(data.buffer.asUint8List(), flush: true);
      return out.path;
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationJobPoll] thumb error: $e');
      return '';
    }
  }

  static Future<void> _ensureRunning() async {
    try {
      final active = await GenerationQueue.activeJobs();
      if (active.isEmpty) return;
      if (await FlutterForegroundTask.isRunningService) return;
      final title = active.length == 1
          ? active.first.runTitle
          : await GenerationQueue.manyTitle(active.length);
      await FlutterForegroundTask.startService(
        serviceId: _serviceId,
        serviceTypes: [ForegroundServiceTypes.dataSync],
        notificationTitle: title,
        notificationText: active.first.runBody,
        notificationIcon: GenerationNotification.serviceIcon,
        callback: generationJobPollCallback,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationJobPoll] start error: $e');
    }
  }

  static Future<void> stop() async {
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GenerationJobPoll] stop error: $e');
      }
    }
  }

  /// The generation screen got the final status itself (app open): take
  /// the job out of the queue, save a ready result to Creations, and tell
  /// the user with a notification when the app is not on screen.
  static Future<void> onTerminalStatus({
    required String jobId,
    required String status,
    String? resultUrl,
    String kind = '',
    String imagePath = '',
  }) async {
    final queued = (await GenerationQueue.jobs())
        .where((j) => j.jobId == jobId)
        .firstOrNull;
    final k = GenerationNotification.normalizeKind(
      kind.isNotEmpty ? kind : (queued?.kind ?? 'photo'),
    );
    final image = imagePath.isNotEmpty ? imagePath : (queued?.imagePath ?? '');
    final completed =
        status == 'completed' && (resultUrl ?? '').trim().isNotEmpty;

    await GenerationQueue.removeJob(jobId);
    GenerationInbox.markProcessed(jobId);
    await NotificationService().cancel(GenerationNotification.idFor(jobId));

    final state = WidgetsBinding.instance.lifecycleState;
    final onScreen = state == null || state == AppLifecycleState.resumed;

    if (!onScreen) {
      GenerationInbox.logBackgroundDone(
        jobId: jobId,
        status: completed ? 'completed' : 'failed',
        kind: k,
        seconds: queued == null
            ? null
            : DateTime.now().difference(queued.startedAt).inSeconds,
      );
      await NotificationService().showGenerationResult(
        id: GenerationNotification.resultIdFor(jobId),
        title: completed
            ? GenerationNotification.readyTitle(
                k,
                name: queued?.templateName ?? '',
              )
            : GenerationNotification.failTitle,
        body: completed
            ? GenerationNotification.readyBody
            : GenerationNotification.failBody,
        payload: GenerationNotification.payload(
          jobId: jobId,
          completed: completed,
          kind: k,
          resultUrl: resultUrl ?? '',
          imagePath: image,
        ),
        details: GenerationNotification.resultDetails(
          thumbPath: queued?.thumbPath ?? '',
        ),
      );
    }

    if (completed) {
      // Seen right away when the app is open (the result screen opens).
      unawaited(
        GenerationInbox.saveResult(
          jobId: jobId,
          kind: k,
          resultUrl: resultUrl!,
          isNew: !onScreen,
        ),
      );
    }
    unawaited(GenerationInbox.refreshActive());
  }

  /// On app start: move an old single pending job into the queue, save
  /// what finished while the app was closed, and resume polling.
  static Future<void> resumePendingIfNeeded() async {
    await init();
    _ensureListener();
    await _migrateLegacyPendingJob();
    await GenerationInbox.process();
    await _ensureRunning();
  }

  /// Before the queue, one job was kept in SharedPreferences.
  static Future<void> _migrateLegacyPendingJob() async {
    final id = PrefService.getString(PrefService.pendingGenerationJobId);
    if (id.isEmpty) return;
    var kind = PrefService.getString(PrefService.pendingGenerationKind);
    if (kind.isEmpty) {
      kind = PrefService.getBool(PrefService.pendingGenerationIsCard)
          ? 'card'
          : (PrefService.getBool(PrefService.pendingGenerationIsVideo)
                ? 'video'
                : 'photo');
    }
    final k = GenerationNotification.normalizeKind(kind);
    await GenerationQueue.addJob(
      GenJob(
        jobId: id,
        kind: k,
        imagePath: PrefService.getString(
          PrefService.pendingGenerationImagePath,
        ),
        startedAt: DateTime.now(),
        runTitle: GenerationNotification.runningTitle(k),
        runBody: GenerationNotification.runningBody,
        readyTitle: GenerationNotification.readyTitle(k),
        readyBody: GenerationNotification.readyBody,
        failTitle: GenerationNotification.failTitle,
        failBody: GenerationNotification.failBody,
      ),
    );
    for (final key in [
      PrefService.pendingGenerationJobId,
      PrefService.pendingGenerationKind,
      PrefService.pendingGenerationIsVideo,
      PrefService.pendingGenerationIsCard,
      PrefService.pendingGenerationImagePath,
      PrefService.pendingGenerationEndpoint,
      PrefService.lastGenerationStatus,
      PrefService.lastGenerationJobId,
      PrefService.lastGenerationResultUrl,
    ]) {
      await PrefService.remove(key);
    }
    await FlutterForegroundTask.removeData(key: 'fg_pending_generation_job_id');
  }
}

/// Background isolate: polls every queued job, keeps one sticky
/// "Creating…" notification per job (when more than one runs) and swaps
/// it for "ready" / "failed" when the job ends.
class GenerationJobPollTaskHandler extends TaskHandler {
  /// A job still not finished after this is given up.
  static const Duration _maxJobAge = Duration(hours: 3);

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _pluginReady = false;
  bool _busy = false;
  bool _stopping = false;

  /// Jobs that currently have their own sticky notification.
  final Set<String> _ongoingShown = {};

  /// Smoothed % per job (fast up to the server value, then a slow creep).
  final Map<String, GenerationProgress> _progress = {};
  DateTime? _lastServerPoll;

  /// Last title|text put on the service notification (skip same updates).
  String _serviceText = '';
  bool _summaryShown = false;
  DateTime? _lastStep;
  int _lastActiveCount = -1;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _busy = false;
    _stopping = false;
    await PrefService.init();
    // Background isolate: main()'s values aren't here.
    await loadAppVersion();
    loadSavedServerUrls();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    if (_busy || _stopping) return;
    _tick();
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onReceiveData(Object data) {}

  /// Android 14+ lets users swipe even the service notification away (the
  /// service keeps running). Put it straight back.
  @override
  void onNotificationDismissed() {
    _serviceText = '';
    if (_busy || _stopping) return;
    _tick();
  }

  Future<void> _initPlugin() async {
    if (_pluginReady) return;
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings(
          GenerationNotification.smallIcon,
        ),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _pluginReady = true;
  }

  Future<void> _tick() async {
    _busy = true;
    try {
      await _initPlugin();
      var active = await GenerationQueue.activeJobs();

      if (active.isEmpty) {
        await _stopIfStillEmpty();
        return;
      }

      // Ask the server every 4 s; move the shown % on every tick.
      final now = DateTime.now();
      final last = _lastServerPoll;
      if (last == null ||
          now.difference(last).inMilliseconds >=
              GenerationJobPollService._serverPollMs - 300) {
        _lastServerPoll = now;
        final headers = _headers();
        for (final job in active) {
          await _pollJob(job, headers);
        }
      }
      final prevStep = _lastStep ?? now;
      _lastStep = now;
      final seconds = now.difference(prevStep).inMilliseconds / 1000;

      active = await GenerationQueue.activeJobs();
      if (active.isEmpty) {
        await _stopIfStillEmpty();
        return;
      }
      for (final job in active) {
        _progressOf(job.jobId).step(seconds.clamp(0, 10).toDouble());
      }
      await _showProgress(active);
    } catch (e) {
      // Network blips etc.: keep polling.
      if (kDebugMode) debugPrint('[GenerationJobPoll] tick error: $e');
    } finally {
      _busy = false;
    }
  }

  Map<String, String> _headers() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'x-platform': Platform.isIOS ? 'ios' : 'android',
      'x-app-version': appVersion,
    };
    final token = PrefService.getString(PrefService.accessToken);
    if (token.isNotEmpty) {
      headers['Authorization'] = token.startsWith('Bearer ')
          ? token
          : 'Bearer $token';
    }
    final deviceId = PrefService.getString(PrefService.deviceId);
    if (deviceId.isNotEmpty) headers['x-device-id'] = deviceId;
    return headers;
  }

  Future<void> _pollJob(GenJob job, Map<String, String> headers) async {
    try {
      final res = await http
          .get(
            Uri.parse('${baseUrl}generations/job/${job.jobId}'),
            headers: headers,
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode == 401) {
        await _finish(job, completed: false);
        return;
      }
      if (res.statusCode != 200) {
        await _giveUpIfTooOld(job);
        return;
      }

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>?;
      if (data == null) return;

      final status = data['status']?.toString().toLowerCase() ?? '';
      final resultUrl = data['resultUrl']?.toString() ?? '';
      _progressOf(job.jobId).setServer((data['progress'] as num?)?.toInt());

      if (status == 'completed' && resultUrl.isNotEmpty) {
        await _finish(job, completed: true, resultUrl: resultUrl);
      } else if (status == 'failed' || status == 'error') {
        await _finish(job, completed: false);
      } else {
        await _giveUpIfTooOld(job);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GenerationJobPoll] poll ${job.jobId} error: $e');
      }
    }
  }

  Future<void> _giveUpIfTooOld(GenJob job) async {
    if (DateTime.now().difference(job.startedAt) > _maxJobAge) {
      await _finish(job, completed: false);
    }
  }

  Future<void> _finish(
    GenJob job, {
    required bool completed,
    String resultUrl = '',
  }) async {
    await GenerationQueue.appendDone(
      GenDone(
        jobId: job.jobId,
        kind: job.kind,
        imagePath: job.imagePath,
        status: completed ? 'completed' : 'failed',
        resultUrl: resultUrl,
        finishedAt: DateTime.now(),
        startedAt: job.startedAt,
      ),
    );
    _progress.remove(job.jobId);

    // Sticky "Creating…" → "ready" / "failed".
    await _cancel(GenerationNotification.idFor(job.jobId));
    _ongoingShown.remove(job.jobId);
    try {
      await _plugin.show(
        GenerationNotification.resultIdFor(job.jobId),
        completed ? job.readyTitle : job.failTitle,
        completed ? job.readyBody : job.failBody,
        GenerationNotification.resultDetails(thumbPath: job.thumbPath),
        payload: GenerationNotification.payload(
          jobId: job.jobId,
          completed: completed,
          kind: job.kind,
          resultUrl: resultUrl,
          imagePath: job.imagePath,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationJobPoll] notify error: $e');
    }

    FlutterForegroundTask.sendDataToMain({
      'event': 'terminal',
      'jobId': job.jobId,
      'status': completed ? 'completed' : 'failed',
    });
  }

  GenerationProgress _progressOf(String jobId) => _progress.putIfAbsent(
    jobId,
    () => GenerationProgress(introPercent: GenerationProgress.introPercent),
  );

  /// - Service notification (owned by flutter_foreground_task, so Android
  ///   keeps it tied to the service): one job → its title and %; several →
  ///   "Creating 2 creations…" and each one's %.
  /// - Each job: its own notification (user's photo + progress bar), in one
  ///   group with its own summary (only when there are 2+, so expanding the
  ///   group lists every creation with its bar).
  /// Posted again every tick, so a swiped one comes back.
  Future<void> _showProgress(List<GenJob> active) async {
    final ids = active.map((j) => j.jobId).toSet();

    // Jobs taken out by the app (finished on screen): drop theirs.
    final drop = _ongoingShown.where((id) => !ids.contains(id)).toList();
    for (final id in drop) {
      await _cancel(GenerationNotification.idFor(id));
      _ongoingShown.remove(id);
      _progress.remove(id);
    }

    int pct(GenJob j) => _progressOf(j.jobId).value.clamp(0, 99);

    // Service notification.
    final single = active.length == 1 ? active.first : null;
    final title = single != null
        ? single.runTitle
        : await GenerationQueue.manyTitle(active.length);
    final text = single != null
        ? '${pct(single)}% · ${single.runBody}'
        : active
              .map((j) {
                final n = j.templateName.trim();
                return n.isEmpty ? '${pct(j)}%' : '$n ${pct(j)}%';
              })
              .join(' · ');
    if ('$title|$text' != _serviceText) {
      _serviceText = '$title|$text';
      try {
        await FlutterForegroundTask.updateService(
          notificationTitle: title,
          notificationText: text,
          notificationIcon: GenerationNotification.serviceIcon,
        );
      } catch (_) {}
    }

    // Group summary: only for 2+ (one job shows on its own). Taking the
    // summary away also takes its children, so they are posted after.
    if (active.length >= 2) {
      try {
        await _plugin.show(
          GenerationNotification.groupSummaryId,
          title,
          active.first.runBody,
          GenerationNotification.summaryDetails(
            title: title,
            lines: [for (final j in active) '${pct(j)}% · ${j.runTitle}'],
            summaryText: active.first.runBody,
          ),
        );
        _summaryShown = true;
      } catch (_) {}
    } else if (_summaryShown) {
      await _cancel(GenerationNotification.groupSummaryId);
      _summaryShown = false;
    }

    for (final job in active) {
      try {
        await _plugin.show(
          GenerationNotification.idFor(job.jobId),
          job.runTitle,
          job.runBody,
          GenerationNotification.progressDetails(
            pct(job),
            thumbPath: job.thumbPath,
          ),
        );
        _ongoingShown.add(job.jobId);
      } catch (_) {}
    }

    if (active.length != _lastActiveCount) {
      _lastActiveCount = active.length;
      FlutterForegroundTask.sendDataToMain({
        'event': 'active',
        'count': active.length,
      });
    }
  }

  /// The app may be adding a job right now: look once more before
  /// stopping.
  Future<void> _stopIfStillEmpty() async {
    await Future.delayed(const Duration(milliseconds: 1500));
    if ((await GenerationQueue.activeJobs()).isNotEmpty) return;
    _stopping = true;
    for (final id in _ongoingShown.toList()) {
      await _cancel(GenerationNotification.idFor(id));
    }
    _ongoingShown.clear();
    await _cancel(GenerationNotification.groupSummaryId);
    _summaryShown = false;
    FlutterForegroundTask.sendDataToMain({'event': 'active', 'count': 0});
    await FlutterForegroundTask.stopService();
  }

  Future<void> _cancel(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }
}
