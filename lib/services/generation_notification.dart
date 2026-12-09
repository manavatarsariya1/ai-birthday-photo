import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../localization/tr_args.dart';

/// Texts, ids and styles of the generation notifications, per feature:
/// `photo`, `video`, `card`, `anniversary`.
///
/// Texts are translated in the main isolate when a job is queued and saved
/// with the job, so the background isolate (no translations) shows them in
/// the app language.
class GenerationNotification {
  GenerationNotification._();

  static const String payloadType = 'generation_result';

  /// App pink, used to tint the notification icon.
  static const Color accent = Color(0xFFFF3D7F);

  /// White silhouette in `res/drawable` (status bar + notification).
  static const String smallIcon = 'ic_stat_notification';

  /// Small icon of the foreground-service notification (manifest meta-data
  /// pointing at [smallIcon]).
  static const NotificationIcon serviceIcon = NotificationIcon(
    metaDataName: 'com.aibirthdayphoto.NOTIFICATION_ICON',
    backgroundColor: accent,
  );

  /// "Creating…" notifications, bundled under the service notification.
  static const String _group = 'generation_jobs';

  /// "Ready" / "failed" ones: their own group, so they stay when the
  /// "Creating…" group summary goes away (Android removes a summary's
  /// children with it).
  static const String _resultGroup = 'generation_results';

  /// Summary of the "Creating…" group (shown when 2+ creations run).
  static const int groupSummaryId = 2602;

  static String normalizeKind(String kind) {
    switch (kind.trim().toLowerCase()) {
      case 'video':
        return 'video';
      case 'card':
        return 'card';
      case 'anniversary':
        return 'anniversary';
      default:
        return 'photo';
    }
  }

  /// One notification id per job (stable in every isolate). Never 2601
  /// (the service's own notification).
  static int idFor(String jobId) {
    var h = 0x811c9dc5;
    for (final c in jobId.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0x7fffffff;
    }
    return 10000 + (h % 1000000);
  }

  /// Id of a job's "ready" / "failed" notification (separate from its
  /// sticky one, so cancelling that one never removes the result).
  static int resultIdFor(String jobId) => idFor(jobId) + 2000000;

  // ── Main isolate (translated) ──────────────────────────────────────────

  /// "Creating your birthday video…", or with the backend category name
  /// first, e.g. "Baby birthday video is being created…". The name is shown
  /// as the backend sends it (any language).
  static String runningTitle(String kind, {String name = ''}) {
    final n = name.trim();
    final named = n.isNotEmpty;
    final String key;
    switch (normalizeKind(kind)) {
      case 'video':
        key = named ? 'notifCreatingVideoNamed' : 'notifCreatingVideo';
      case 'card':
        key = named ? 'notifCreatingCardNamed' : 'notifCreatingCard';
      case 'anniversary':
        key = named
            ? 'notifCreatingAnniversaryNamed'
            : 'notifCreatingAnniversary';
      default:
        key = named ? 'notifCreatingPhotoNamed' : 'notifCreatingPhoto';
    }
    return named ? key.trFill({'name': n}) : key.tr;
  }

  static String get runningBody => 'notifCreatingBody'.tr;

  /// "Creating {count} creations…" with the count left in, filled by the
  /// background isolate. GetX turns `{count}` into `@count` when it
  /// loads the language files, so both forms are filled.
  static String get manyTitleTemplate => 'notifCreatingMany'.tr;

  static bool hasCountSlot(String template) =>
      template.contains('{count}') || template.contains('@count');

  static String manyTitle(String template, int count) =>
      template.replaceAll('{count}', '$count').replaceAll('@count', '$count');

  /// "Your birthday video is ready! 🎬", or with the category name first,
  /// e.g. "Baby birthday video is ready! 🎬".
  static String readyTitle(String kind, {String name = ''}) {
    final n = name.trim();
    final named = n.isNotEmpty;
    final String key;
    switch (normalizeKind(kind)) {
      case 'video':
        key = named ? 'notifReadyVideoNamed' : 'notifReadyVideo';
      case 'card':
        key = named ? 'notifReadyCardNamed' : 'notifReadyCard';
      case 'anniversary':
        key = named ? 'notifReadyAnniversaryNamed' : 'notifReadyAnniversary';
      default:
        key = named ? 'notifReadyPhotoNamed' : 'notifReadyPhoto';
    }
    return named ? key.trFill({'name': n}) : key.tr;
  }

  static String get readyBody => 'notifReadyBody'.tr;
  static String get failTitle => 'notifFailedTitle'.tr;
  static String get failBody => 'notifFailedBody'.tr;

  static String readyCountTitle(int count) =>
      'creationsReadyTitle'.trFill({'count': '$count'});

  // ── Any isolate ────────────────────────────────────────────────────────

  /// Tap payload: everything needed to open the result.
  static String payload({
    required String jobId,
    required bool completed,
    required String kind,
    String resultUrl = '',
    String imagePath = '',
  }) {
    return jsonEncode({
      'type': payloadType,
      'status': completed ? 'completed' : 'failed',
      'jobId': jobId,
      'resultUrl': resultUrl,
      'kind': normalizeKind(kind),
      'imagePath': imagePath,
    });
  }

  /// The user's photo when there is one, else the app logo.
  static AndroidBitmap<Object> _largeIcon(String thumbPath) {
    if (thumbPath.isNotEmpty && File(thumbPath).existsSync()) {
      return FilePathAndroidBitmap(thumbPath);
    }
    return const DrawableResourceAndroidBitmap('ic_notification_large');
  }

  /// "Ready" / "failed" notification: alerts, can be swiped away. Shows
  /// the user's photo and, as sub-text, the template name.
  static NotificationDetails resultDetails({
    String thumbPath = '',
    String templateName = '',
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'generation_job_result',
        'Generation Results',
        channelDescription: 'Notifies when background generation finishes',
        importance: Importance.high,
        priority: Priority.high,
        autoCancel: true,
        icon: smallIcon,
        color: accent,
        groupKey: _resultGroup,
        largeIcon: _largeIcon(thumbPath),
        subText: templateName.trim().isEmpty ? null : templateName.trim(),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  /// "Creating…" notification of one job: silent, sticky, with the user's
  /// photo, the template name and the progress (spinning bar when the
  /// server gives no percent; "45%" next to the app name when it does).
  /// Summary of the "Creating…" group: collapsed it shows [title] and a line
  /// per creation; expanded, Android lists each creation's own notification
  /// (photo + progress bar).
  static NotificationDetails summaryDetails({
    required String title,
    required List<String> lines,
    required String summaryText,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'generation_job_progress',
        'Generation Progress (each)',
        channelDescription: 'Shows each creation while it is being made',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        playSound: false,
        enableVibration: false,
        icon: smallIcon,
        color: accent,
        groupKey: _group,
        setAsGroupSummary: true,
        styleInformation: InboxStyleInformation(
          lines,
          contentTitle: title,
          summaryText: summaryText,
        ),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      ),
    );
  }

  static NotificationDetails progressDetails(
    int? progress, {
    String thumbPath = '',
  }) {
    final p = progress?.clamp(0, 100);
    final known = p != null && p > 0;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'generation_job_progress',
        'Generation Progress (each)',
        channelDescription: 'Shows each creation while it is being made',
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        playSound: false,
        enableVibration: false,
        showProgress: true,
        maxProgress: 100,
        progress: known ? p : 0,
        indeterminate: !known,
        icon: smallIcon,
        color: accent,
        groupKey: _group,
        largeIcon: _largeIcon(thumbPath),
        subText: known ? '$p%' : null,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      ),
    );
  }
}
