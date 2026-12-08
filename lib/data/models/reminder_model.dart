import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../localization/tr_args.dart';

import '../../utils/reminder_l10n.dart';

class ReminderModel {
  final String id;
  final String fullName;
  final String occasion;
  final String relationship;
  final int month;
  final int day;
  final int? birthYear;
  final bool repeatAnnually;
  final List<String> notificationTimings;
  final int reminderHour;
  final int reminderMinute;
  final bool isAm;
  final String? photoPath;
  final Color avatarColor;

  const ReminderModel({
    required this.id,
    required this.fullName,
    required this.occasion,
    required this.relationship,
    required this.month,
    required this.day,
    this.birthYear,
    this.repeatAnnually = true,
    this.notificationTimings = const ['on_day', '1_day'],
    this.reminderHour = 9,
    this.reminderMinute = 0,
    this.isAm = true,
    this.photoPath,
    required this.avatarColor,
  });

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'R';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// The day clamped to the month's length in [year], so Feb 29 falls on
  /// Feb 28 in non-leap years instead of rolling over to Mar 1.
  static DateTime _dateIn(int year, int month, int day) {
    final maxDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day.clamp(1, maxDay));
  }

  DateTime get nextOccurrence {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var candidate = _dateIn(now.year, month, day);
    if (candidate.isBefore(today)) {
      candidate = _dateIn(now.year + 1, month, day);
    }
    return candidate;
  }

  int get daysUntil {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextOccurrence.difference(today).inDays;
  }

  /// THIS WEEK = within 7 days; THIS MONTH = later in the current calendar
  /// month (so a Jan date never shows under December's "This Month");
  /// everything else is LATER.
  String get section {
    final d = daysUntil;
    if (d <= 7) return 'THIS WEEK';
    final now = DateTime.now();
    final next = nextOccurrence;
    if (next.year == now.year && next.month == now.month) return 'THIS MONTH';
    return 'LATER';
  }

  String get displayTitle {
    final occasionLabel = ReminderL10n.occasion(occasion);
    // Birthday / Anniversary with a year: "Neel's 27th Birthday",
    // "Tushar's 31st Anniversary".
    if ((occasion == 'Birthday' || occasion == 'Anniversary') &&
        birthYear != null) {
      final years = nextOccurrence.year - birthYear!;
      if (years > 0) {
        return (occasion == 'Birthday'
                ? 'personsOrdinalBirthday'
                : 'personsOrdinalAnniversary')
            .trFill({'name': fullName, 'ordinal': ReminderL10n.ordinal(years)});
      }
    }
    return occasion == 'Birthday'
        ? 'personsBirthday'.trFill({'name': fullName})
        : 'personsOccasion'.trFill({
            'name': fullName,
            'occasion': occasionLabel,
          });
  }

  String get displaySubtitle {
    final d = daysUntil;
    if (d == 0) return 'todayShort'.tr;
    if (d == 1) return 'tomorrow'.tr;
    final dateStr = '${ReminderL10n.shortMonthName(month)} $day';
    // Within this week: the day name ("Thu, Dec 11"), not "Next Week".
    if (d <= 7) {
      return '${ReminderL10n.weekday(nextOccurrence.weekday)}, $dateStr';
    }
    // The occasion is already in the title, so the subtitle is just the date.
    return dateStr;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'occasion': occasion,
    'relationship': relationship,
    'month': month,
    'day': day,
    'birthYear': birthYear,
    'repeatAnnually': repeatAnnually,
    'notificationTimings': notificationTimings,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'isAm': isAm,
    'photoPath': photoPath,
    'avatarColor': avatarColor.toARGB32(),
  };

  factory ReminderModel.fromJson(Map<String, dynamic> json) {
    return ReminderModel(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      occasion: json['occasion']?.toString() ?? 'Birthday',
      relationship: json['relationship']?.toString() ?? 'Friend',
      month: (json['month'] as num?)?.toInt() ?? 1,
      day: (json['day'] as num?)?.toInt() ?? 1,
      birthYear: (json['birthYear'] as num?)?.toInt(),
      repeatAnnually: json['repeatAnnually'] != false,
      notificationTimings: json['notificationTimings'] is List
          ? (json['notificationTimings'] as List)
                .map((e) => e.toString())
                .toList()
          : const ['on_day'],
      reminderHour: (json['reminderHour'] as num?)?.toInt() ?? 9,
      reminderMinute: (json['reminderMinute'] as num?)?.toInt() ?? 0,
      isAm: json['isAm'] != false,
      photoPath: json['photoPath']?.toString(),
      avatarColor: Color((json['avatarColor'] as num?)?.toInt() ?? 0xFFE91E63),
    );
  }
}
