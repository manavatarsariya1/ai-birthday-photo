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
