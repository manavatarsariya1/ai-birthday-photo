import 'dart:async';

import 'package:get/get.dart';

import '../../constant/app_strings.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../utils/reminder_l10n.dart';

class AgeCalculatorController extends GetxController {
  DateTime currentDate = DateTime.now();
  final Rx<DateTime> dob = DateTime(2000, 8, 12).obs;

  // Calculated result values
  final RxInt years = 0.obs;
  final RxInt months = 0.obs;
  final RxInt days = 0.obs;
  final RxString nextBirthdayFormatted = ''.obs;
  final RxString nextBirthdayWeekday = ''.obs;
  final RxInt totalYears = 0.obs;
  final RxInt totalMonths = 0.obs;
  final RxInt totalWeeks = 0.obs;
  final RxInt totalDays = 0.obs;
  final RxInt totalHours = 0.obs;
  final RxInt totalMinutes = 0.obs;
  final RxInt totalSeconds = 0.obs;
  Timer? _liveTimer;

  static List<String> get shortMonths => [
    for (var i = 1; i <= 12; i++) ReminderL10n.shortMonthName(i),
  ];

  static List<String> get weekdays => [
    AppStrings.weekdayMonday,
    AppStrings.weekdayTuesday,
    AppStrings.weekdayWednesday,
    AppStrings.weekdayThursday,
    AppStrings.weekdayFriday,
    AppStrings.weekdaySaturday,
    AppStrings.weekdaySunday,
  ];

  String formatDate(DateTime d, {bool withComma = true}) {
    final mon = ReminderL10n.shortMonthName(d.month);
    return withComma ? '${d.day} $mon, ${d.year}' : '${d.day} $mon ${d.year}';
  }

  void updateDob(int day, int month, int year) {
    final maxDay = DateTime(year, month + 1, 0).day;
    final clampedDay = day.clamp(1, maxDay);
    final picked = DateTime(year, month, clampedDay);
    // Date of birth can't be in the future: fall back to today.
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    dob.value = picked.isAfter(today) ? today : picked;
  }

  void calculateAge() {
    LogEventManager.logEvent('age_calculator_calculate_click');
    currentDate = DateTime.now();
    final birth = dob.value;
    final today = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    );

    // Calendar age: whole months from the birth date (day clamped to the
    // month's length), then the days left after that date. Same result as
    // Python's relativedelta, e.g. 15 Mar 2000 → 14 Mar 2025 is
    // 24 years 11 months 27 days.
    var totalWholeMonths =
        (today.year - birth.year) * 12 + (today.month - birth.month);
    if (_addMonths(birth, totalWholeMonths).isAfter(today)) {
      totalWholeMonths -= 1;
    }
    if (totalWholeMonths < 0) totalWholeMonths = 0;
    final anchor = _addMonths(birth, totalWholeMonths);
    final d = _calendarDaysBetween(anchor, today);

    years.value = totalWholeMonths ~/ 12;
    months.value = totalWholeMonths % 12;
    days.value = d < 0 ? 0 : d;

    // Next birthday (29 Feb → 28 Feb in non-leap years). Today's birthday
    // counts as the next one.
    var nextBday = _birthdayIn(today.year, birth);
    if (nextBday.isBefore(today)) {
      nextBday = _birthdayIn(today.year + 1, birth);
    }
    nextBirthdayFormatted.value = formatDate(nextBday, withComma: false);
    nextBirthdayWeekday.value = weekdays[nextBday.weekday - 1];

    // Total lived
    _updateLivedTotals();
    startLiveTicker();

    ADService.showInterstitialOnCondition(
      adLabel: ADLabelKey.ageCalculateButtonTap,
      onProceed: () => Get.toNamed(AppRoutes.ageResult),
    );
  }

  /// Totals from the date of birth (00:00) to now. Days are counted on the
  /// calendar (UTC dates) so a daylight-saving change never drops a day;
  /// hours / minutes / seconds add today's clock time on top.
  void _updateLivedTotals() {
    currentDate = DateTime.now();
    final birth = dob.value;
    final today = DateTime(
      currentDate.year,
      currentDate.month,
      currentDate.day,
    );
    var tDays = _calendarDaysBetween(birth, today);
    if (tDays < 0) tDays = 0;

    final tHours = tDays * 24 + currentDate.hour;
    final tMinutes = tHours * 60 + currentDate.minute;
    final tSeconds = tMinutes * 60 + currentDate.second;

    totalYears.value = years.value;
    totalMonths.value = years.value * 12 + months.value;
    totalWeeks.value = tDays ~/ 7;
    totalDays.value = tDays;
    totalHours.value = tHours;
    totalMinutes.value = tMinutes;
    totalSeconds.value = tSeconds;
  }

  /// Largest number shown in full; anything above shows as `999999999999+`.
  static const int maxShownTotal = 999999999999;

  String totalText(int value) =>
      value > maxShownTotal ? '$maxShownTotal+' : '$value';

  static int _daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  static int _calendarDaysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  /// [date] plus [count] months, day clamped to the month's length.
  static DateTime _addMonths(DateTime date, int count) {
    final monthIndex = date.month - 1 + count;
    final year = date.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final day = date.day.clamp(1, _daysInMonth(year, month));
    return DateTime(year, month, day);
  }

  static DateTime _birthdayIn(int year, DateTime birth) {
    final day = birth.day.clamp(1, _daysInMonth(year, birth.month));
    return DateTime(year, birth.month, day);
  }

  void startLiveTicker() {
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateLivedTotals();
    });
  }

  void stopLiveTicker() {
    _liveTimer?.cancel();
    _liveTimer = null;
  }

  @override
  void onClose() {
    stopLiveTicker();
    super.onClose();
  }
}
