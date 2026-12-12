import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../constant/app_strings.dart';
import '../../data/models/reminder_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/log_event_manager.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_app_sheets.dart';
import '../../utils/common_photo_picker_sheet.dart';
import '../../utils/pref_service.dart';
import '../../utils/reminder_l10n.dart';

class RemindersController extends GetxController {
  static const String _storageKey = PrefService.savedReminders;

  @override
  void onInit() {
    super.onInit();
    _loadReminders();
  }

  void _loadReminders() {
    final raw = PrefService.getString(_storageKey);
    if (raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List;
      reminders.assignAll(
        list
            .map((e) => ReminderModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } catch (_) {}
  }

  Future<void> _persistReminders() async {
    final encoded = jsonEncode(reminders.map((e) => e.toJson()).toList());
    await PrefService.setValue(_storageKey, encoded);
  }

  final RxList<ReminderModel> reminders = <ReminderModel>[].obs;
  String? _editingReminderId;
  bool get isEditing => _editingReminderId != null;

  // Add Reminder form state
  final TextEditingController nameController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  final RxString nameErrorText = ''.obs;
  final RxString selectedOccasion = 'Birthday'.obs;
  final RxString selectedRelationship = 'Best Friend'.obs;
  final RxInt selectedMonth = DateTime.now().month.obs;
  final RxInt selectedDay = DateTime.now().day.obs;
  final RxInt selectedYear = 1998.obs;
  final RxBool repeatAnnually = true.obs;
  final RxList<String> selectedTimings = <String>['on_day', '1_day'].obs;
  final RxInt reminderHour = 9.obs;
  final RxInt reminderMinute = 0.obs;
  final RxBool isAm = true.obs;
  final RxString selectedPhotoPath = ''.obs;

  static const List<String> occasions = [
    'Birthday',
    'Anniversary',
    'Wedding',
    'Graduation',
  ];

  static const List<String> relationships = [
    'Best Friend',
    'Sister',
    'Mom',
    'Partner',
    'Brother',
    'Daughter',
    'Son',
    'Other',
  ];

  static List<String> get monthNames =>
      List.generate(12, (i) => ReminderL10n.monthName(i + 1));

  static List<String> get shortMonthNames =>
      List.generate(12, (i) => ReminderL10n.shortMonthName(i + 1));

  /// Reminders of one section, soonest first.
  List<ReminderModel> _sectionSorted(String section) =>
      reminders.where((r) => r.section == section).toList()
        ..sort((a, b) => a.daysUntil.compareTo(b.daysUntil));

  List<ReminderModel> get thisWeekReminders => _sectionSorted('THIS WEEK');

  List<ReminderModel> get thisMonthReminders => _sectionSorted('THIS MONTH');

  List<ReminderModel> get laterReminders => _sectionSorted('LATER');

  String get formattedSelectedDate =>
      '${ReminderL10n.monthName(selectedMonth.value)} ${selectedDay.value}';

  static int offsetDaysForTiming(String key) {
    switch (key) {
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

  DateTime _nextOccurrenceForSelection() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final maxDayThisYear = DateTime(now.year, selectedMonth.value + 1, 0).day;
    var target = DateTime(
      now.year,
      selectedMonth.value,
      selectedDay.value.clamp(1, maxDayThisYear),
    );
    if (target.isBefore(today)) {
      final maxDayNextYear = DateTime(
        now.year + 1,
        selectedMonth.value + 1,
        0,
      ).day;
      target = DateTime(
        now.year + 1,
        selectedMonth.value,
        selectedDay.value.clamp(1, maxDayNextYear),
      );
    }
    return target;
  }

  int get daysUntilSelectedDate {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return _nextOccurrenceForSelection().difference(today).inDays;
  }

  bool isTimingAvailable(String key) {
    if (repeatAnnually.value) return true;
    return offsetDaysForTiming(key) <= daysUntilSelectedDate;
  }

  void syncValidTimings() {
    selectedTimings.removeWhere((k) => !isTimingAvailable(k));
    if (selectedTimings.isEmpty) {
      selectedTimings.add('on_day');
    }
  }

  void setRepeatAnnually(bool value) {
    repeatAnnually.value = value;
    syncValidTimings();
  }

  void updateSelectedDate(int month, int day) {
    final monthDays = month == 2 ? 29 : DateTime(2001, month + 1, 0).day;
    selectedMonth.value = month;
    selectedDay.value = day.clamp(1, monthDays);
    clampBirthDateToToday();
    syncValidTimings();
  }

  /// A birthday can't be in the future: when the birth year is this year,
  /// the day/month can't be after today. Other occasions are not limited.
  bool get limitDateToToday =>
      selectedOccasion.value == 'Birthday' &&
      selectedYear.value >= DateTime.now().year;

  /// Pulls the selected day/month back to today if it is a future birth date
  /// (e.g. after the year was changed to this year).
  void clampBirthDateToToday() {
    if (!limitDateToToday) return;
    final now = DateTime.now();
    final isFuture =
        selectedMonth.value > now.month ||
        (selectedMonth.value == now.month && selectedDay.value > now.day);
    if (!isFuture) return;
    selectedMonth.value = now.month;
    selectedDay.value = now.day;
    syncValidTimings();
  }

  int get turningAge => DateTime.now().year - selectedYear.value;

  String get formattedReminderTime => ReminderL10n.formatTime(
    reminderHour.value,
    reminderMinute.value,
    isAm.value,
  );

  /// Clears validation errors so a fresh / re-opened form starts clean.
  void clearFormErrors() {
    nameErrorText.value = '';
  }

  void resetForm() {
    final now = DateTime.now();
    clearFormErrors();
    nameController.clear();
    selectedOccasion.value = 'Birthday';
    selectedRelationship.value = 'Best Friend';
    selectedMonth.value = now.month;
    selectedDay.value = now.day;
    selectedYear.value = 1998;
    repeatAnnually.value = true;
    selectedTimings.assignAll(['on_day', '1_day']);
    reminderHour.value = 9;
    reminderMinute.value = 0;
    isAm.value = true;
    selectedPhotoPath.value = '';
  }

  void openAddReminder() {
    LogEventManager.logEvent('reminders_create_click');
    ADService.showInterstitialOnCondition(
      adLabel: ADLabelKey.reminderFabTap,
      onProceed: () {
        _editingReminderId = null;
        resetForm();
        Get.toNamed(AppRoutes.addReminder);
      },
    );
  }

  void openEditReminder(ReminderModel item) {
    LogEventManager.logEvent('reminder_detail_edit_click');
    _editingReminderId = item.id;
    clearFormErrors();
    nameController.text = item.fullName;
    selectedOccasion.value = item.occasion;
    selectedRelationship.value = item.relationship;
    selectedMonth.value = item.month;
    selectedDay.value = item.day;
    selectedYear.value = item.birthYear ?? 1998;
    repeatAnnually.value = item.repeatAnnually;
    selectedTimings.assignAll(item.notificationTimings);
    reminderHour.value = item.reminderHour;
    reminderMinute.value = item.reminderMinute;
    isAm.value = item.isAm;
    selectedPhotoPath.value = item.photoPath ?? '';
    syncValidTimings();
    Get.toNamed(AppRoutes.addReminder);
  }

  void toggleRepeatAnnually(String id, bool value) {
    final index = reminders.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final old = reminders[index];
    final validTimings = value
        ? old.notificationTimings
        : old.notificationTimings
              .where((k) => offsetDaysForTiming(k) <= old.daysUntil)
              .toList();
    final updated = ReminderModel(
      id: old.id,
      fullName: old.fullName,
      occasion: old.occasion,
      relationship: old.relationship,
      month: old.month,
      day: old.day,
      birthYear: old.birthYear,
      repeatAnnually: value,
      notificationTimings: validTimings.isEmpty ? ['on_day'] : validTimings,
      reminderHour: old.reminderHour,
      reminderMinute: old.reminderMinute,
      isAm: old.isAm,
      photoPath: old.photoPath,
      avatarColor: old.avatarColor,
    );
    reminders[index] = updated;
    NotificationService().scheduleReminderNotifications(updated);
    _persistReminders();
  }

  void deleteReminder(String id) {
    LogEventManager.logEvent('reminder_detail_delete_click');
    reminders.removeWhere((r) => r.id == id);
    NotificationService().cancelReminderNotifications(id);
    _persistReminders();
    Get.back();
  }

  void toggleTiming(String key) {
    if (!isTimingAvailable(key)) {
      AppToast.showInfo(AppStrings.enableRepeatOrFutureDate);
      return;
    }
    if (selectedTimings.contains(key)) {
      selectedTimings.remove(key);
    } else {
      selectedTimings.add(key);
    }
  }

  Future<void> pickPhoto() async {
    final path = await CommonPhotoPickerSheet.show();
    if (path != null && path.isNotEmpty) {
      selectedPhotoPath.value = path;
    }
  }

  /// True from a successful save until its ad is done: a second tap on
  /// Save meanwhile must not add the reminder twice.
  bool _isSaving = false;

  void saveReminder() {
    if (_isSaving) return;
    final name = nameController.text.trim();
    if (name.isEmpty) {
      nameErrorText.value = AppStrings.pleaseEnterFullName;
      nameFocusNode.requestFocus();
      return;
    }

    final validTimings = selectedTimings.where(isTimingAvailable).toList();
    if (validTimings.isEmpty) {
      AppToast.showError(AppStrings.selectAtLeastOneTiming);
      return;
    }

    if (!repeatAnnually.value) {
      final now = DateTime.now();
      final hour24 = (reminderHour.value % 12) + (isAm.value ? 0 : 12);
      final targetDate = _nextOccurrenceForSelection();
      final baseDt = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
        hour24,
        reminderMinute.value,
      );
      final hasFutureNotification = validTimings.any(
        (t) => baseDt
            .subtract(Duration(days: offsetDaysForTiming(t)))
            .isAfter(now),
      );
      if (!hasFutureNotification) {
        AppToast.showError(AppStrings.reminderTimePassed);
        return;
      }
    }

    const palette = [
      AppColors.avatarPurple,
      AppColors.avatarBlue,
      AppColors.primaryPink,
      AppColors.primaryOrange,
    ];
    final color = palette[reminders.length % palette.length];

    final isEditing = _editingReminderId != null;
    ReminderModel? savedItem;
    if (isEditing) {
      final idx = reminders.indexWhere((r) => r.id == _editingReminderId);
      if (idx != -1) {
        savedItem = ReminderModel(
          id: _editingReminderId!,
          fullName: name,
          occasion: selectedOccasion.value,
          relationship: selectedRelationship.value,
          month: selectedMonth.value,
          day: selectedDay.value,
          birthYear: selectedYear.value,
          repeatAnnually: repeatAnnually.value,
          notificationTimings: validTimings,
          reminderHour: reminderHour.value,
          reminderMinute: reminderMinute.value,
          isAm: isAm.value,
          photoPath: selectedPhotoPath.value.isNotEmpty
              ? selectedPhotoPath.value
              : null,
          avatarColor: reminders[idx].avatarColor,
        );
        reminders[idx] = savedItem;
      }
      _editingReminderId = null;
    } else {
      savedItem = ReminderModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        fullName: name,
        occasion: selectedOccasion.value,
        relationship: selectedRelationship.value,
        month: selectedMonth.value,
        day: selectedDay.value,
        birthYear: selectedYear.value,
        repeatAnnually: repeatAnnually.value,
        notificationTimings: validTimings,
        reminderHour: reminderHour.value,
        reminderMinute: reminderMinute.value,
        isAm: isAm.value,
        photoPath: selectedPhotoPath.value.isNotEmpty
            ? selectedPhotoPath.value
            : null,
        avatarColor: color,
      );
      reminders.add(savedItem);
    }

    if (savedItem != null) {
      // Saved first, so the reminder is safe whatever happens with the ad.
      NotificationService().scheduleReminderNotifications(savedItem);
      _persistReminders();
      LogEventManager.logEvent('add_reminder_save_click');
      _isSaving = true;
      // Interstitial (add or edit), then the permission ask, toast and back.
      ADService.showInterstitialOnCondition(
        adLabel: ADLabelKey.reminderSaveEditButtonAd,
        onProceed: () {
          _isSaving = false;
          _ensureNotificationPermission();
          AppToast.showSuccess(
            isEditing
                ? AppStrings.reminderUpdatedSuccess
                : AppStrings.reminderSavedSuccess,
          );
          Get.back();
        },
      );
    } else {
      AppToast.showError(AppStrings.failedToSaveReminder);
    }
  }

  /// A reminder can't notify while notifications are blocked: ask when one
  /// is saved, and schedule everything again if the user allows it.
  Future<void> _ensureNotificationPermission() async {
    try {
      final status = await Permission.notification.status;
      if (status.isGranted) {
        LogEventManager.logReminderNotificationPermission(
          result: 'already_allowed',
        );
        await _ensureExactAlarmPermission();
        return;
      }
      final result = await Permission.notification.request();
      LogEventManager.logReminderNotificationPermission(
        result: result.isGranted
            ? 'allowed'
            : result.isPermanentlyDenied
            ? 'permanently_denied'
            : 'denied',
      );
      if (result.isGranted) {
        await NotificationService().rescheduleSavedReminders();
        await _ensureExactAlarmPermission();
      }
    } catch (_) {}
  }

  /// "Alarms & reminders" (Android 12+): without it the reminder can arrive
  /// late or not at the set time. Asked on every save while it is off (the
  /// Home ask is skipped when the notification prompt was closed).
  Future<void> _ensureExactAlarmPermission() async {
    if (!Platform.isAndroid) return;
    final service = NotificationService();
    if (await service.canScheduleExactAlarms()) return;
    // Let the Add Reminder screen close first.
    await Future.delayed(const Duration(milliseconds: 450));
    if (Get.isBottomSheetOpen ?? false) return;
    LogEventManager.logEvent('reminder_save_exact_alarm_ask');
    await CommonAppSheets.showExactAlarmPermission(
      onAllow: () async {
        final granted = await service.requestExactAlarmPermission();
        LogEventManager.logEvent(
          granted ? 'exact_alarm_granted' : 'exact_alarm_denied',
        );
        if (granted) await service.rescheduleSavedReminders();
      },
    );
  }

  @override
  void onClose() {
    nameController.dispose();
    nameFocusNode.dispose();
    super.onClose();
  }
}
