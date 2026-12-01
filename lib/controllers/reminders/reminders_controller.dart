import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models/reminder_model.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../ui/camera/in_app_camera_screen.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_photo_picker_sheet.dart';
import '../../utils/pref_service.dart';

class RemindersController extends GetxController {
  static const String _storageKey = 'saved_reminders_v1';

  @override
  void onInit() {
    super.onInit();
    _loadReminders();
  }

  void _loadReminders() {
    final raw = PrefService.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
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
  ];

  static const List<String> monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  List<ReminderModel> get thisWeekReminders =>
      reminders.where((r) => r.section == 'THIS WEEK').toList();

  List<ReminderModel> get thisMonthReminders =>
      reminders.where((r) => r.section == 'THIS MONTH').toList();

  List<ReminderModel> get laterReminders =>
      reminders.where((r) => r.section == 'LATER').toList();

  String get formattedSelectedDate =>
      '${monthNames[selectedMonth.value - 1]} ${selectedDay.value}';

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
      final maxDayNextYear =
          DateTime(now.year + 1, selectedMonth.value + 1, 0).day;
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
    selectedMonth.value = month;
    selectedDay.value = day;
    syncValidTimings();
  }

  int get turningAge => DateTime.now().year - selectedYear.value;

  String get formattedReminderTime {
    final h = reminderHour.value.toString().padLeft(2, '0');
    final m = reminderMinute.value.toString().padLeft(2, '0');
    final period = isAm.value ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  void resetForm() {
    final now = DateTime.now();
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
    _editingReminderId = null;
    resetForm();
    Get.toNamed(AppRoutes.addReminder);
  }

  void openEditReminder(ReminderModel item) {
    LogEventManager.logEvent('reminder_detail_edit_click');
    _editingReminderId = item.id;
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
      AppToast.showInfo(
        'Enable Repeat Annually or choose a future date for this timing',
      );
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

  Future<void> _pickFromInAppCamera() async {
    try {
      final result = await Get.to(() => const InAppCameraScreen());
      if (result is XFile) {
        selectedPhotoPath.value = result.path;
      } else if (result is String && result.isNotEmpty) {
        selectedPhotoPath.value = result;
      }
    } catch (_) {}
  }

  Future<void> _pickFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null) {
        selectedPhotoPath.value = picked.path;
      }
    } catch (_) {}
  }

  void saveReminder() {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      nameErrorText.value = 'Please enter full name';
      nameFocusNode.requestFocus();
      return;
    }

    final validTimings = selectedTimings.where(isTimingAvailable).toList();
    if (validTimings.isEmpty) {
      AppToast.showError('Please select at least one notification timing');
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
        AppToast.showError(
          'Reminder time has already passed. Pick a future time or turn on Repeat Annually.',
        );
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
      NotificationService().scheduleReminderNotifications(savedItem);
      _persistReminders();
      LogEventManager.logEvent('add_reminder_save_click');
      AppToast.showSuccess(
        isEditing
            ? 'Reminder updated successfully!'
            : 'Reminder saved successfully!',
      );
      Get.back();
    } else {
      AppToast.showError('Failed to save reminder');
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    nameFocusNode.dispose();
    super.onClose();
  }
}
