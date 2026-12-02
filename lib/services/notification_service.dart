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

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../data/models/reminder_model.dart';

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

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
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

  Future<void> scheduleReminderNotifications(ReminderModel item) async {
    try {
      await initialize();
      await cancelReminderNotifications(item.id);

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
            final maxDayNextYear =
                DateTime(targetDate.year + 1, targetDate.month + 1, 0).day;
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

        final bodyText = offsetDays == 0
            ? "Today is ${item.fullName}'s ${item.occasion}!"
            : "${item.fullName}'s ${item.occasion} is in $offsetDays day${offsetDays > 1 ? 's' : ''}!";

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
            '${item.occasion} Reminder',
            bodyText,
            tz.TZDateTime.from(scheduled, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents:
                item.repeatAnnually ? DateTimeComponents.dateAndTime : null,
          );
          if (kDebugMode) {
            debugPrint(
                'Scheduled exact notification for ${item.fullName} at $scheduled (tz: ${tz.local.name}, repeatAnnually: ${item.repeatAnnually})');
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Exact alarm failed ($e), falling back to inexact');
          }
          await _plugin.zonedSchedule(
            _notificationIdFor(item.id, i),
            '${item.occasion} Reminder',
            bodyText,
            tz.TZDateTime.from(scheduled, tz.local),
            details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents:
                item.repeatAnnually ? DateTimeComponents.dateAndTime : null,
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


