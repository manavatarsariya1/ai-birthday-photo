import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'generation_notification.dart';

/// One generation the app is waiting for.
class GenJob {
  final String jobId;

  /// `photo`, `video`, `card` or `anniversary`.
  final String kind;
  final String imagePath;
  final DateTime startedAt;

  /// Texts translated in the main isolate (background has none).
  final String runTitle;
  final String runBody;
  final String readyTitle;
  final String readyBody;
  final String failTitle;
  final String failBody;

  /// Backend category (sub-category) name, e.g. "Baby", shown first in the
  /// notification titles so each creation is told apart. May be empty.
  final String templateName;

  /// Small copy of the user's photo for the notification picture. May be
  /// empty.
  final String thumbPath;

  const GenJob({
    required this.jobId,
    required this.kind,
    required this.imagePath,
    required this.startedAt,
    this.runTitle = _dRunTitle,
    this.runBody = _dRunBody,
    this.readyTitle = _dReadyTitle,
    this.readyBody = _dReadyBody,
    this.failTitle = _dFailTitle,
    this.failBody = _dFailBody,
    this.templateName = '',
    this.thumbPath = '',
  });

  // English fallbacks.
  static const _dRunTitle = 'Creating your birthday photo…';
  static const _dRunBody =
      "You can leave the app. We'll let you know when it's ready.";
  static const _dReadyTitle = 'Your creation is ready! 🎉';
  static const _dReadyBody = 'Tap to see it now.';
  static const _dFailTitle = "Couldn't finish your creation";
  static const _dFailBody = 'Something went wrong. Open the app to try again.';

  Map<String, dynamic> toJson() => {
    'jobId': jobId,
    'kind': kind,
    'imagePath': imagePath,
    'startedAt': startedAt.toIso8601String(),
    'runTitle': runTitle,
    'runBody': runBody,
    'readyTitle': readyTitle,
    'readyBody': readyBody,
    'failTitle': failTitle,
    'failBody': failBody,
    'templateName': templateName,
    'thumbPath': thumbPath,
  };

  factory GenJob.fromJson(Map<String, dynamic> j) {
    String s(String k, String fallback) {
      final v = j[k]?.toString() ?? '';
      return v.trim().isEmpty ? fallback : v;
    }

    return GenJob(
      jobId: j['jobId']?.toString() ?? '',
      kind: GenerationNotification.normalizeKind(j['kind']?.toString() ?? ''),
      imagePath: j['imagePath']?.toString() ?? '',
      startedAt:
          DateTime.tryParse(j['startedAt']?.toString() ?? '') ?? DateTime.now(),
      runTitle: s('runTitle', _dRunTitle),
      runBody: s('runBody', _dRunBody),
      readyTitle: s('readyTitle', _dReadyTitle),
      readyBody: s('readyBody', _dReadyBody),
      failTitle: s('failTitle', _dFailTitle),
      failBody: s('failBody', _dFailBody),
      templateName: j['templateName']?.toString() ?? '',
      thumbPath: j['thumbPath']?.toString() ?? '',
    );
  }
}

/// A job that ended while the app was away (written by the background
/// service, read by the app).
class GenDone {
  final String jobId;
  final String kind;
  final String imagePath;

  /// `completed` or `failed`.
  final String status;
  final String resultUrl;
  final DateTime finishedAt;

  /// When the job started (for the time it took). Null in old entries.
  final DateTime? startedAt;

  const GenDone({
    required this.jobId,
    required this.kind,
    required this.imagePath,
    required this.status,
    required this.resultUrl,
    required this.finishedAt,
    this.startedAt,
  });

  bool get completed => status == 'completed';

  /// Seconds from start to finish, or null when unknown.
  int? get seconds =>
      startedAt == null ? null : finishedAt.difference(startedAt!).inSeconds;

  Map<String, dynamic> toJson() => {
    'jobId': jobId,
    'kind': kind,
    'imagePath': imagePath,
    'status': status,
    'resultUrl': resultUrl,
    'finishedAt': finishedAt.toIso8601String(),
    if (startedAt != null) 'startedAt': startedAt!.toIso8601String(),
  };

  factory GenDone.fromJson(Map<String, dynamic> j) => GenDone(
    jobId: j['jobId']?.toString() ?? '',
    kind: GenerationNotification.normalizeKind(j['kind']?.toString() ?? ''),
    imagePath: j['imagePath']?.toString() ?? '',
    status: j['status']?.toString() ?? 'failed',
    resultUrl: j['resultUrl']?.toString() ?? '',
    finishedAt:
        DateTime.tryParse(j['finishedAt']?.toString() ?? '') ?? DateTime.now(),
    startedAt: DateTime.tryParse(j['startedAt']?.toString() ?? ''),
  );
}

/// Shared store of the generation queue, readable from the app and from
/// the background service (the foreground-task store is native, so both
/// isolates see the same data — SharedPreferences caches per isolate).
///
/// Writers, to avoid lost updates:
/// - the queue ([jobs]) is written only by the app;
/// - the finished list ([done]) is appended only by the background
///   service; the app trims it only while the service is stopped.
class GenerationQueue {
  GenerationQueue._();

  static const String _kJobs = 'gen_queue_v1';
  static const String _kDone = 'gen_done_v1';
  static const String _kManyTitle = 'gen_many_title';

  static Future<List<Map<String, dynamic>>> _readList(String key) async {
    try {
      final raw = await FlutterForegroundTask.getData(key: key);
      if (raw is! String || raw.isEmpty) return [];
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list.whereType<Map>().map(Map<String, dynamic>.from).toList();
    } catch (e) {
      if (kDebugMode) debugPrint('[GenerationQueue] read $key error: $e');
      return [];
    }
  }

  static Future<void> _writeList(String key, List<Object> list) async {
    await FlutterForegroundTask.saveData(key: key, value: jsonEncode(list));
  }

  // ── Queue ──────────────────────────────────────────────────────────────

  static Future<List<GenJob>> jobs() async {
    final list = await _readList(_kJobs);
    return list.map(GenJob.fromJson).where((j) => j.jobId.isNotEmpty).toList();
  }

  /// App only.
  static Future<void> addJob(GenJob job) async {
    final list = await jobs();
    list.removeWhere((j) => j.jobId == job.jobId);
    list.add(job);
    await _writeList(_kJobs, list.map((j) => j.toJson()).toList());
  }

  /// App only.
  static Future<void> removeJob(String jobId) async {
    final list = await jobs();
    final before = list.length;
    list.removeWhere((j) => j.jobId == jobId);
    if (list.length == before) return;
    await _writeList(_kJobs, list.map((j) => j.toJson()).toList());
  }

  /// "Creating {count} creations…" template (translated by the app).
  static Future<void> saveManyTitle(String template) =>
      FlutterForegroundTask.saveData(key: _kManyTitle, value: template);

  static Future<String> manyTitle(int count) async {
    var template = 'Creating {count} creations…';
    try {
      final v = await FlutterForegroundTask.getData(key: _kManyTitle);
      if (v is String && GenerationNotification.hasCountSlot(v)) template = v;
    } catch (_) {}
    return GenerationNotification.manyTitle(template, count);
  }

  // ── Finished ───────────────────────────────────────────────────────────

  static Future<List<GenDone>> done() async {
    final list = await _readList(_kDone);
    return list.map(GenDone.fromJson).where((d) => d.jobId.isNotEmpty).toList();
  }

  /// Background service only. Keeps the last 2 weeks (results live 15
  /// days on the server).
  static Future<void> appendDone(GenDone entry) async {
    final list = await done();
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    list.removeWhere(
      (d) => d.jobId == entry.jobId || d.finishedAt.isBefore(cutoff),
    );
    list.add(entry);
    await _writeList(_kDone, list.map((d) => d.toJson()).toList());
  }

  /// App only, and only while the service is stopped.
  static Future<void> removeDone(Set<String> jobIds) async {
    if (jobIds.isEmpty) return;
    final list = await done();
    final before = list.length;
    list.removeWhere((d) => jobIds.contains(d.jobId));
    if (list.length == before) return;
    await _writeList(_kDone, list.map((d) => d.toJson()).toList());
  }

  /// Jobs still waiting for a result.
  static Future<List<GenJob>> activeJobs() async {
    final all = await jobs();
    if (all.isEmpty) return all;
    final finished = (await done()).map((d) => d.jobId).toSet();
    return all.where((j) => !finished.contains(j.jobId)).toList();
  }
}
