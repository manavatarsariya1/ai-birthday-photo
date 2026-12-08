import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../constant/app_constant.dart';
import '../controllers/home/home_controller.dart';
import '../utils/pref_service.dart';

/// Top-level entry used by [FlutterForegroundTask.startService].
@pragma('vm:entry-point')
void generationJobPollCallback() {
  FlutterForegroundTask.setTaskHandler(GenerationJobPollTaskHandler());
}

/// Persists active generation jobs and keeps polling via an Android
/// foreground service after the UI is closed/killed (within OS limits).
class GenerationJobPollService {
  GenerationJobPollService._();

  static const int _serviceId = 2601;
  static const String _fgJobIdKey = 'fg_pending_generation_job_id';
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
        eventAction: ForegroundTaskEventAction.repeat(2000),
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
    final map = Map<String, dynamic>.from(data);
    final event = map['event']?.toString();
    if (event == 'terminal') {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchCredits();
      }
    }
  }

  static Future<void> savePendingJob({
    required String jobId,
    bool isVideo = false,
    bool isCard = false,
    String imagePath = '',
    String endpoint = '',
  }) async {
    await PrefService.setValue(PrefService.pendingGenerationJobId, jobId);
    await PrefService.setValue(PrefService.pendingGenerationIsVideo, isVideo);
    await PrefService.setValue(PrefService.pendingGenerationIsCard, isCard);
    await PrefService.setValue(
      PrefService.pendingGenerationImagePath,
      imagePath,
    );
    await PrefService.setValue(PrefService.pendingGenerationEndpoint, endpoint);
    await PrefService.remove(PrefService.lastGenerationStatus);
    await PrefService.remove(PrefService.lastGenerationResultUrl);
    await PrefService.remove(PrefService.lastGenerationJobId);
    await FlutterForegroundTask.saveData(key: _fgJobIdKey, value: jobId);
  }

  static Future<void> clearPendingJob() async {
    await PrefService.remove(PrefService.pendingGenerationJobId);
    await PrefService.remove(PrefService.pendingGenerationIsVideo);
    await PrefService.remove(PrefService.pendingGenerationIsCard);
    await PrefService.remove(PrefService.pendingGenerationImagePath);
    await PrefService.remove(PrefService.pendingGenerationEndpoint);
    await FlutterForegroundTask.removeData(key: _fgJobIdKey);
  }

  static String? get pendingJobId {
    final id = PrefService.getString(PrefService.pendingGenerationJobId);
    return id.isEmpty ? null : id;
  }

  static Future<void> start({
    required String jobId,
    bool isVideo = false,
    bool isCard = false,
    String imagePath = '',
    String endpoint = '',
  }) async {
    if (jobId.isEmpty) return;
    await init();
    _ensureListener();

    final existing = pendingJobId;
    if (existing == jobId && await FlutterForegroundTask.isRunningService) {
      return;
    }

    await savePendingJob(
      jobId: jobId,
      isVideo: isVideo,
      isCard: isCard,
      imagePath: imagePath,
      endpoint: endpoint,
    );

    final permission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (permission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.restartService();
      return;
    }

    await FlutterForegroundTask.startService(
      serviceId: _serviceId,
      serviceTypes: [ForegroundServiceTypes.dataSync],
      notificationTitle: 'Creating your birthday magic…',
      notificationText: 'We will keep working even if you leave the app.',
      callback: generationJobPollCallback,
    );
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

  /// Call when UI (or background) reaches a terminal status.
  static Future<void> onTerminalStatus({
    required String jobId,
    required String status,
    String? resultUrl,
  }) async {
    await PrefService.setValue(PrefService.lastGenerationStatus, status);
    await PrefService.setValue(PrefService.lastGenerationJobId, jobId);
    await PrefService.setValue(
      PrefService.lastGenerationResultUrl,
      resultUrl ?? '',
    );
    await clearPendingJob();
    await stop();
  }

  /// On cold start: resume polling if a job is still pending, or refresh
  /// credits if a background poll already finished.
  static Future<void> resumePendingIfNeeded() async {
    await init();
    _ensureListener();

    final lastStatus = PrefService.getString(
      PrefService.lastGenerationStatus,
    ).toLowerCase();
    if (lastStatus == 'completed' ||
        lastStatus == 'failed' ||
        lastStatus == 'error') {
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchCredits();
      }
      await PrefService.remove(PrefService.lastGenerationStatus);
      await PrefService.remove(PrefService.lastGenerationResultUrl);
      await PrefService.remove(PrefService.lastGenerationJobId);
    }

    final jobId = pendingJobId;
    if (jobId == null || jobId.isEmpty) return;

    if (await FlutterForegroundTask.isRunningService) return;

    await start(
      jobId: jobId,
      isVideo: PrefService.getBool(PrefService.pendingGenerationIsVideo),
      isCard: PrefService.getBool(PrefService.pendingGenerationIsCard),
      imagePath: PrefService.getString(PrefService.pendingGenerationImagePath),
      endpoint: PrefService.getString(PrefService.pendingGenerationEndpoint),
    );
  }
}

class GenerationJobPollTaskHandler extends TaskHandler {
  bool _busy = false;
  bool _finished = false;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    // A (re)started service is for a new job: don't let the previous job's
    // "finished" state stop this one from being polled.
    _busy = false;
    _finished = false;
    await PrefService.init();
    final jobId = await _resolveJobId();
    if (jobId == null || jobId.isEmpty) {
      await FlutterForegroundTask.stopService();
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    if (_busy || _finished) return;
    _pollOnce();
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onReceiveData(Object data) {}

  Future<String?> _resolveJobId() async {
    final fromFg = await FlutterForegroundTask.getData(
      key: GenerationJobPollService._fgJobIdKey,
    );
    if (fromFg is String && fromFg.isNotEmpty) return fromFg;
    final fromPrefs = PrefService.getString(PrefService.pendingGenerationJobId);
    return fromPrefs.isEmpty ? null : fromPrefs;
  }

  Future<void> _pollOnce() async {
    _busy = true;
    try {
      await PrefService.init();
      // Background isolate: main()'s values aren't here, load the version.
      await loadAppVersion();
      // Same backend as the app (from Remote Config, saved on the phone).
      loadSavedServerUrls();
      final jobId = await _resolveJobId();
      if (jobId == null || jobId.isEmpty) {
        _finished = true;
        await FlutterForegroundTask.stopService();
        return;
      }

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
      if (deviceId.isNotEmpty) {
        headers['x-device-id'] = deviceId;
      }

      final res = await http
          .get(Uri.parse('${baseUrl}generations/job/$jobId'), headers: headers)
          .timeout(const Duration(seconds: 30));

      if (res.statusCode == 401) {
        await _finish(
          jobId: jobId,
          status: 'error',
          message: 'Session expired while generating.',
        );
        return;
      }

      if (res.statusCode != 200) return;

      final decoded = jsonDecode(res.body) as Map<String, dynamic>;
      final data = decoded['data'] as Map<String, dynamic>?;
      if (data == null) return;

      final status = data['status']?.toString().toLowerCase() ?? '';
      final resultUrl = data['resultUrl']?.toString();

      if (status == 'completed') {
        await _finish(
          jobId: jobId,
          status: 'completed',
          resultUrl: resultUrl,
          message: 'Your creation is ready! Open the app to view it.',
        );
        return;
      }

      if (status == 'failed' || status == 'error') {
        final errMsg =
            data['error']?.toString() ?? 'Generation failed. Please try again.';
        await _finish(jobId: jobId, status: status, message: errMsg);
      }
    } catch (e) {
      // Network blips: keep polling.
      if (kDebugMode) {
        debugPrint('[GenerationJobPoll] poll error: $e');
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _finish({
    required String jobId,
    required String status,
    String? resultUrl,
    String? message,
  }) async {
    if (_finished) return;
    _finished = true;

    await PrefService.setValue(PrefService.lastGenerationStatus, status);
    await PrefService.setValue(PrefService.lastGenerationJobId, jobId);
    await PrefService.setValue(
      PrefService.lastGenerationResultUrl,
      resultUrl ?? '',
    );
    await PrefService.remove(PrefService.pendingGenerationJobId);
    await PrefService.remove(PrefService.pendingGenerationIsVideo);
    await PrefService.remove(PrefService.pendingGenerationIsCard);
    await PrefService.remove(PrefService.pendingGenerationImagePath);
    await PrefService.remove(PrefService.pendingGenerationEndpoint);
    await FlutterForegroundTask.removeData(
      key: GenerationJobPollService._fgJobIdKey,
    );

    FlutterForegroundTask.sendDataToMain({
      'event': 'terminal',
      'jobId': jobId,
      'status': status,
      'resultUrl': resultUrl ?? '',
    });

    if (message != null && message.isNotEmpty) {
      await _showLocalNotification(
        title: status == 'completed' ? 'Creation ready' : 'Generation ended',
        body: message,
      );
    }

    await FlutterForegroundTask.stopService();
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
  }) async {
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const iosSettings = DarwinInitializationSettings();
      await plugin.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
      );
      await plugin.show(
        2601,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'generation_job_result',
            'Generation Results',
            channelDescription: 'Notifies when background generation finishes',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[GenerationJobPoll] notification error: $e');
      }
    }
  }
}
