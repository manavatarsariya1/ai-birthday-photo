// ============================================================
// NotificationService — Firebase Messaging Stub
// ============================================================
// This is a reusable stub located under lib/services/.
// Uncomment & implement when adding Firebase Cloud Messaging (FCM) to a project.
//
// Required packages (add to pubspec.yaml):
//   firebase_messaging: ^15.0.0
//   flutter_local_notifications: ^18.0.0
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/reminder_model.dart';
import '../localization/tr_args.dart';
import '../utils/pref_service.dart';
import '../utils/reminder_l10n.dart';
import 'generation_notification.dart';
import 'generation_result_opener.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // FCM Token
  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    _configureLocalTimeZone();

    const androidSettings = AndroidInitializationSettings(
      GenerationNotification.smallIcon,
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) =>
          GenerationResultOpener.handlePayload(response.payload),
    );

    _initialized = true;

    // App opened by tapping a notification while it was killed.
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        GenerationResultOpener.handlePayload(
          launch?.notificationResponse?.payload,
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Notification launch details error: $e');
    }
  }

  /// "Creation ready" / "failed" notification shown from the app itself.
  Future<void> showGenerationResult({
    required int id,
    required String title,
    required String body,
    required String payload,
    NotificationDetails? details,
  }) async {
    try {
      await initialize();
      await _plugin.show(
        id,
        title,
        body,
        details ?? GenerationNotification.resultDetails(),
        payload: payload,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Generation notification error: $e');
    }
  }

  Future<void> cancel(int id) async {
    try {
      await initialize();
      await _plugin.cancel(id);
    } catch (_) {}
  }

  Future<void> requestPermissions() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);
  }

  // ── Exact alarms ("Alarms & reminders") ──────────────────────
  // Android 14+ turns this off by default for new installs. Without it
  // reminders fall back to inexact alarms and can arrive minutes late.

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// True when reminders can fire at the exact minute (always true off
  /// Android, and on Android below 12).
  Future<bool> canScheduleExactAlarms() async {
    if (!Platform.isAndroid) return true;
    try {
      await initialize();
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Opens the system "Alarms & reminders" page and waits for the user to
  /// come back. Returns whether exact alarms are now allowed.
  Future<bool> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      await initialize();
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      if (kDebugMode) debugPrint('Exact alarm request error: $e');
    }
    return canScheduleExactAlarms();
  }

  /// Re-schedules every saved reminder, e.g. after exact alarms were
  /// allowed, so ones scheduled as inexact become exact.
  Future<void> rescheduleSavedReminders() async {
    final raw = PrefService.getString(PrefService.savedReminders);
    if (raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List;
      for (final e in list) {
        await scheduleReminderNotifications(
          ReminderModel.fromJson(e as Map<String, dynamic>),
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Reschedule reminders error: $e');
    }
  }

  void _configureLocalTimeZone() {
    try {
      final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offsetMs) {
          tz.setLocalLocation(loc);
          return;
        }
      }
    } catch (_) {}
  }

  int _notificationIdFor(String reminderId, int slot) {
    return (reminderId.hashCode & 0x0FFFFFFF) + slot;
  }

  int _offsetDaysForTiming(String timing) {
    switch (timing) {
      case '1_day':
        return 1;
      case '3_days':
        return 3;
      case '1_week':
        return 7;
      case '2_weeks':
        return 14;
      case 'on_day':
      default:
        return 0;
    }
  }

  /// The app's own on/off switch (Settings → Notification Preferences).
  static bool get isEnabledInApp =>
      PrefService.getBool(PrefService.notificationsEnabled, defaultValue: true);

  /// Settings toggle: on → re-schedule every saved reminder; off → cancel
  /// all of them (nothing new is scheduled while it stays off).
  Future<void> setEnabledInApp(bool enabled) async {
    await PrefService.setValue(PrefService.notificationsEnabled, enabled);
    if (enabled) {
      await rescheduleSavedReminders();
    } else {
      await _cancelSavedReminders();
    }
  }

  Future<void> _cancelSavedReminders() async {
    final raw = PrefService.getString(PrefService.savedReminders);
    if (raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List;
      for (final e in list) {
        final id = (e as Map<String, dynamic>)['id']?.toString() ?? '';
        if (id.isNotEmpty) await cancelReminderNotifications(id);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Cancel saved reminders error: $e');
    }
  }

  Future<void> scheduleReminderNotifications(ReminderModel item) async {
    try {
      await initialize();
      await cancelReminderNotifications(item.id);
      // Turned off in Settings: keep it cancelled.
      if (!isEnabledInApp) return;

      final hour24 = (item.reminderHour % 12) + (item.isAm ? 0 : 12);
      final targetDate = item.nextOccurrence;
      final baseDateTime = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        hour24,
        item.reminderMinute,
      );

      final timings = item.notificationTimings.isEmpty
          ? const ['on_day']
          : item.notificationTimings;

      final now = DateTime.now();
      for (int i = 0; i < timings.length && i < 6; i++) {
        final offsetDays = _offsetDaysForTiming(timings[i]);
        var scheduled = baseDateTime.subtract(Duration(days: offsetDays));
        if (!scheduled.isAfter(now)) {
          if (item.repeatAnnually) {
            final maxDayNextYear = DateTime(
              targetDate.year + 1,
              targetDate.month + 1,
              0,
            ).day;
            final nextYearDate = DateTime(
              targetDate.year + 1,
              targetDate.month,
              targetDate.day.clamp(1, maxDayNextYear),
              hour24,
              item.reminderMinute,
            );
            scheduled = nextYearDate.subtract(Duration(days: offsetDays));
          } else {
            continue;
          }
        }

        final occasionLabel = ReminderL10n.occasion(item.occasion);
        final params = {'name': item.fullName, 'occasion': occasionLabel};
        final bodyText = offsetDays == 0
            ? 'reminderNotifToday'.trFill(params)
            : offsetDays == 1
            ? 'reminderNotifTomorrow'.trFill(params)
            : 'reminderNotifInDays'.trFill({...params, 'days': '$offsetDays'});
        final titleText = 'reminderNotifTitle'.trFill({
          'occasion': occasionLabel,
        });

        const details = NotificationDetails(
          android: AndroidNotificationDetails(
            'birthday_reminders',
            'Birthday Reminders',
            channelDescription: 'Notifications for upcoming birthdays & events',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        );

        try {
          await _plugin.zonedSchedule(
            _notificationIdFor(item.id, i),
            titleText,
            bodyText,
            tz.TZDateTime.from(scheduled, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: item.repeatAnnually
                ? DateTimeComponents.dateAndTime
                : null,
          );
          if (kDebugMode) {
            debugPrint(
              'Scheduled exact notification for ${item.fullName} at $scheduled (tz: ${tz.local.name}, repeatAnnually: ${item.repeatAnnually})',
            );
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Exact alarm failed ($e), falling back to inexact');
          }
          await _plugin.zonedSchedule(
            _notificationIdFor(item.id, i),
            titleText,
            bodyText,
            tz.TZDateTime.from(scheduled, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: item.repeatAnnually
                ? DateTimeComponents.dateAndTime
                : null,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Schedule reminder notification error: $e');
      }
    }
  }

  Future<void> cancelReminderNotifications(String reminderId) async {
    try {
      await initialize();
      for (int i = 0; i < 6; i++) {
        await _plugin.cancel(_notificationIdFor(reminderId, i));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Cancel reminder notification error: $e');
      }
    }
  }

  //
  // // Handle foreground messages
  // FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
  //
  // // Handle background/terminated taps
  // FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
}

// void _handleForegroundMessage(RemoteMessage message) {
//   // Show local notification or in-app banner
// }

// void _handleNotificationTap(RemoteMessage message) {
//   // Navigate based on message data
// }
