import 'package:get/get.dart';
import '../localization/tr_args.dart';

/// Display-only helpers. Storage values stay in English.
class ReminderL10n {
  ReminderL10n._();

  static String occasion(String value) {
    switch (value) {
      case 'Birthday':
        return 'occasionBirthday'.tr;
      case 'Anniversary':
        return 'occasionAnniversary'.tr;
      case 'Wedding':
        return 'occasionWedding'.tr;
      case 'Graduation':
        return 'occasionGraduation'.tr;
      default:
        return value;
    }
  }

  /// Date field label for the occasion ("Birthday Date", "Wedding Date", …).
  static String dateLabel(String occasion) {
    switch (occasion) {
      case 'Anniversary':
        return 'anniversaryDate'.tr;
      case 'Wedding':
        return 'weddingDate'.tr;
      case 'Graduation':
        return 'graduationDate'.tr;
      default:
        return 'birthdayDate'.tr;
    }
  }

  /// Year field label ("Include birth year", "Include wedding year", …).
  static String yearLabel(String occasion) {
    switch (occasion) {
      case 'Anniversary':
        return 'includeAnniversaryYear'.tr;
      case 'Wedding':
        return 'includeWeddingYear'.tr;
      case 'Graduation':
        return 'includeGraduationYear'.tr;
      default:
        return 'includeBirthYear'.tr;
    }
  }

  /// Badge next to the year: how many years this occasion marks this year
  /// ("Turning 28 this year", "5 years married this year", …).
  static String yearBadge(String occasion, int years) {
    final n = years < 0 ? 0 : years;
    final params = {'years': '$n', 'age': '$n'};
    switch (occasion) {
      case 'Anniversary':
        return n == 0
            ? 'anniversaryFirstYear'.tr
            : 'anniversaryYearsThisYear'.trFill(params);
      case 'Wedding':
        return n == 0
            ? 'weddingThisYear'.tr
            : 'weddingYearsThisYear'.trFill(params);
      case 'Graduation':
        return n == 0
            ? 'graduatedThisYear'.tr
            : 'graduationYearsThisYear'.trFill(params);
      default:
        return n == 0 ? 'bornThisYear'.tr : 'turningAgeThisYear'.trFill(params);
    }
  }

  static String relationship(String value) {
    switch (value) {
      case 'Best Friend':
        return 'relationshipBestFriend'.tr;
      case 'Sister':
        return 'relationshipSister'.tr;
      case 'Mom':
        return 'relationshipMom'.tr;
      case 'Partner':
        return 'relationshipPartner'.tr;
      case 'Brother':
        return 'relationshipBrother'.tr;
      case 'Daughter':
        return 'relationshipDaughter'.tr;
      case 'Son':
        return 'relationshipSon'.tr;
      case 'Other':
        return 'relationshipOther'.tr;
      default:
        return value;
    }
  }

  static String monthName(int month) {
    const keys = [
      'monthJanuary',
      'monthFebruary',
      'monthMarch',
      'monthApril',
      'monthMay',
      'monthJune',
      'monthJuly',
      'monthAugust',
      'monthSeptember',
      'monthOctober',
      'monthNovember',
      'monthDecember',
    ];
    if (month < 1 || month > 12) return '';
    return keys[month - 1].tr;
  }

  static String shortMonthName(int month) {
    const keys = [
      'monthJan',
      'monthFeb',
      'monthMar',
      'monthApr',
      'monthMayShort',
      'monthJun',
      'monthJul',
      'monthAug',
      'monthSep',
      'monthOct',
      'monthNov',
      'monthDec',
    ];
    if (month < 1 || month > 12) return '';
    return keys[month - 1].tr;
  }

  static String weekday(int weekday) {
    const keys = [
      'weekdayMon',
      'weekdayTue',
      'weekdayWed',
      'weekdayThu',
      'weekdayFri',
      'weekdaySat',
      'weekdaySun',
    ];
    if (weekday < 1 || weekday > 7) return '';
    return keys[weekday - 1].tr;
  }

  static String period(bool isAm) => isAm ? 'periodAm'.tr : 'periodPm'.tr;

  /// Reminder time as shown everywhere in the flow, e.g. "09:00 AM".
  static String formatTime(int hour, int minute, bool isAm) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m ${period(isAm)}';
  }

  /// Age for `personsOrdinalBirthday`. Only English adds a suffix here
  /// ("25th"); the other languages carry their own suffix in the string
  /// itself (e.g. Hindi "{ordinal}वाँ", German "{ordinal}.").
  static String ordinal(int n) {
    if ((Get.locale?.languageCode ?? 'en') != 'en') return '$n';
    if (n % 100 >= 11 && n % 100 <= 13) return '${n}th';
    switch (n % 10) {
      case 1:
        return '${n}st';
      case 2:
        return '${n}nd';
      case 3:
        return '${n}rd';
      default:
        return '${n}th';
    }
  }

  static String timingTitle(String key) {
    switch (key) {
      case 'on_day':
        return 'onTheDay'.tr;
      case '1_day':
        return 'oneDayBefore'.tr;
      case '3_days':
        return 'threeDaysBefore'.tr;
      case '1_week':
        return 'oneWeekBefore'.tr;
      default:
        return key;
    }
  }

  static String timingSubtitle(String key, {String? onDayTime}) {
    switch (key) {
      case 'on_day':
        return 'timePrompt'.trFill({'time': onDayTime ?? ''});
      case '1_day':
        return 'oneDayBeforeSub'.tr;
      case '3_days':
        return 'threeDaysBeforeSub'.tr;
      case '1_week':
        return 'oneWeekBeforeSub'.tr;
      default:
        return '';
    }
  }
}
