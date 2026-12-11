import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../localization/app_translations.dart';
import '../../constant/app_constant.dart';
import '../../constant/app_constant.dart' as app_constant;
import '../../controllers/home/home_controller.dart';
import '../../controllers/language/language_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/api_service.dart';
import '../../services/log_event_manager.dart';
import '../../services/notification_service.dart';
import '../../services/paywall_flow_service.dart';
import '../../utils/app_toast.dart';
import '../../utils/pref_service.dart';
import '../../utils/restore_purchase_helper.dart';

class SettingsController extends GetxController with WidgetsBindingObserver {
  final RxBool notificationsEnabled = true.obs;
  // Real version (loaded at start-up from pubspec), refreshed below.
  final RxString appVersion = app_constant.appVersion.obs;

  // Feedback form state
  final RxInt selectedMoodIndex = 3.obs;
  final RxString selectedTopic = 'New Style / Template'.obs;
  final TextEditingController feedbackController = TextEditingController();
  final RxInt feedbackLength = 0.obs;

  /// Shown under the feedback box when the user tries to type only /
  /// leading spaces. Cleared as soon as real text is typed.
  final RxBool feedbackSpaceWarning = false.obs;
  final RxBool isSubmittingFeedback = false.obs;

  static const List<Map<String, String>> moods = [
    // 'label' (English) goes to analytics; 'key' is shown, translated.
    {'emoji': '😪', 'label': 'Tiring', 'key': 'moodTiring'},
    {'emoji': '😐', 'label': 'Neutral', 'key': 'moodNeutral'},
    {'emoji': '😊', 'label': 'Supported', 'key': 'moodSupported'},
    {'emoji': '💖', 'label': 'Loving it', 'key': 'moodLovingIt'},
    {'emoji': '🌟', 'label': 'Lifesaver', 'key': 'moodLifesaver'},
  ];

  static const List<String> topics = [
    'New Style / Template',
    'AI Photo Quality',
    'Video Generation',
    'Birthday Reminders',
    'Bug or Glitch',
    'Other Ideas',
  ];

  /// Translation key for each topic. The English topic itself is what goes
  /// to the backend and analytics; only the chip text is translated.
  static const Map<String, String> topicKeys = {
    'New Style / Template': 'topicNewStyleTemplate',
    'AI Photo Quality': 'topicAiPhotoQuality',
    'Video Generation': 'topicVideoGeneration',
    'Birthday Reminders': 'topicBirthdayReminders',
    'Bug or Glitch': 'topicBugOrGlitch',
    'Other Ideas': 'topicOtherIdeas',
  };

  @override
  void onInit() {
    super.onInit();
    _loadPackageInfo();
    WidgetsBinding.instance.addObserver(this);
    refreshNotificationToggle();
    feedbackController.addListener(() {
      feedbackLength.value = feedbackController.text.trim().length;
      if (feedbackController.text.trim().isNotEmpty) {
        feedbackSpaceWarning.value = false;
      }
    });
  }

  // ── Notification toggle ─────────────────────────────────────
  // On only when the app switch is on AND the phone allows notifications.

  Future<void> refreshNotificationToggle() async {
    final granted = (await Permission.notification.status).isGranted;
    final on = granted && NotificationService.isEnabledInApp;
    // Just allowed in the phone's Settings: schedule the reminders again.
    if (on && !notificationsEnabled.value) {
      NotificationService().rescheduleSavedReminders();
    }
    notificationsEnabled.value = on;
  }

  /// Back from the phone's Settings page: show the real state.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshNotificationToggle();
  }

  Future<void> toggleNotifications(bool turnOn) async {
    LogEventManager.logEvent(
      turnOn ? 'settings_notification_on' : 'settings_notification_off',
    );
    final service = NotificationService();
    if (!turnOn) {
      notificationsEnabled.value = false;
      await service.setEnabledInApp(false);
      return;
    }
    var status = await Permission.notification.status;
    if (!status.isGranted) status = await Permission.notification.request();
    if (status.isGranted) {
      notificationsEnabled.value = true;
      await service.setEnabledInApp(true);
      return;
    }
    // Blocked by the phone: turn the app switch on and open Settings; the
    // toggle updates when the user comes back.
    await PrefService.setValue(PrefService.notificationsEnabled, true);
    notificationsEnabled.value = false;
    await openAppSettings();
  }

  Future<void> _loadPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      appVersion.value = info.version;
    } catch (_) {}
  }

  String get currentLanguageDisplayName {
    // Read from the static list: the Language screen's controller is gone
    // once the user is back on Home, which used to show just "hi" / "es".
    final code = AppTranslations.codeOf(Get.locale);
    for (final l in LanguageController.allLanguages) {
      if (l.code == code) return l.name;
    }
    return 'English';
  }

  void openPaywall() {
    LogEventManager.logEvent('settings_upgrade_click');
    PaywallFlowService.openInApp();
  }

  void openReminders() {
    LogEventManager.logEvent('settings_reminders_click');
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().selectedTabIndex.value = 2;
    }
  }

  void openLanguage() {
    LogEventManager.logEvent('settings_language_click');
    Get.toNamed(AppRoutes.language, arguments: {'fromSettings': true});
  }

  void openFeedback({bool fromResult = false}) {
    LogEventManager.logEvent(
      fromResult ? 'result_feedback_open' : 'settings_feedback_click',
    );
    feedbackController.clear();
    feedbackSpaceWarning.value = false;
    selectedMoodIndex.value = 3;
    selectedTopic.value = 'New Style / Template';
    Get.toNamed(AppRoutes.feedback);
  }

  String _mapTopicToCategory(String topic) {
    switch (topic) {
      case 'Bug or Glitch':
        return 'bug';
      case 'Other Ideas':
        return 'other';
      default:
        return 'feature';
    }
  }

  Future<void> submitFeedback() async {
    if (isSubmittingFeedback.value) return;
    // Detailed feedback is optional: empty is fine. Only text made of
    // nothing but spaces is rejected (with the warning under the box).
    final raw = feedbackController.text;
    final message = raw.trim();
    if (raw.isNotEmpty && message.isEmpty) {
      feedbackSpaceWarning.value = true;
      return;
    }

    isSubmittingFeedback.value = true;
    try {
      final rating = selectedMoodIndex.value + 1;
      final category = _mapTopicToCategory(selectedTopic.value);

      LogEventManager.logEvent('feedback_submit_click', {
        'mood': moods[selectedMoodIndex.value]['label'] ?? '',
        'topic': selectedTopic.value,
        'rating': rating,
      });

      final response = await ApiService.post(
        url: '${baseUrl}feedback/submit',
        requiresAuth: true,
        body: {
          'rating': rating,
          'category': category,
          // What the user typed; if they typed nothing, the topic they
          // chose (English name, so it reads the same in any app language).
          'message': message.isNotEmpty ? message : selectedTopic.value,
        },
      );

      if (response != null &&
          (response.statusCode == 200 || response.statusCode == 201)) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == true) {
          Get.back();
          // Our own translated text (the backend message is English).
          AppToast.showSuccess('feedbackSubmittedSuccessfully'.tr);
          return;
        }
        AppToast.showError('failedToSubmitFeedback'.tr);
      } else {
        AppToast.showError('failedToSubmitFeedback'.tr);
      }
    } catch (_) {
      AppToast.showError('somethingWentWrongTryAgain'.tr);
    } finally {
      isSubmittingFeedback.value = false;
    }
  }

  /// Real RevenueCat restore (loader + result message). Success turns
  /// premium on everywhere (ads off, Pro banner hidden) at once.
  Future<void> restorePurchases() async {
    if (RestorePurchaseHelper.isBusy) return;
    LogEventManager.logEvent('settings_restore_purchases_click');
    final outcome = await RestorePurchaseHelper.run();
    if (outcome == null) return;
    if (outcome.isSuccess) {
      LogEventManager.logSettingsRestorePurchaseSuccess();
      if (Get.isRegistered<HomeController>()) {
        unawaited(Get.find<HomeController>().fetchCredits());
      }
    } else {
      LogEventManager.logSettingsRestorePurchaseFailed(error: outcome.reason);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    feedbackController.dispose();
    super.onClose();
  }
}
