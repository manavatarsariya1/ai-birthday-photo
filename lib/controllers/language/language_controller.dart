import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/language_model.dart';
import '../../routes/app_routes.dart';
import '../../services/notification_service.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/log_event_manager.dart';
import '../../services/remote_config_service.dart';
import '../../utils/pref_service.dart';

class LanguageController extends GetxController {
  static const String _prefSelectedLanguage = PrefService.selectedLanguageCode;

  final RxString selectedCode = 'en'.obs;
  final RxInt adRefreshTick = 0.obs;

  static const String _defaultListLanguage =
      'en, hi, es, fr, de, ar, ru, ko, vi, fil';

  /// All supported languages (also used by Settings to show the name).
  static const List<LanguageModel> allLanguages = [
    LanguageModel(
      code: 'en',
      name: 'English',
      subtitle: 'United States • Global',
      flagEmoji: '🇺🇸',
    ),
    LanguageModel(
      code: 'hi',
      name: 'हिन्दी',
      subtitle: 'Hindi • भारत',
      flagEmoji: '🇮🇳',
    ),
    LanguageModel(
      code: 'es',
      name: 'Español',
      subtitle: 'Spanish • América Latina y España',
      flagEmoji: '🇪🇸',
    ),
    LanguageModel(
      code: 'fr',
      name: 'Français',
      subtitle: 'French • France & Canada',
      flagEmoji: '🇫🇷',
    ),
    LanguageModel(
      code: 'de',
      name: 'Deutsch',
      subtitle: 'German • Deutschland & Österreich',
      flagEmoji: '🇩🇪',
    ),
    LanguageModel(
      code: 'ar',
      name: 'العربية',
      subtitle: 'Arabic • الشرق الأوسط',
      flagEmoji: '🇸🇦',
    ),
    LanguageModel(
      code: 'ru',
      name: 'Русский',
      subtitle: 'Russian • Россия',
      flagEmoji: '🇷🇺',
    ),
    LanguageModel(
      code: 'ko',
      name: '한국어',
      subtitle: 'Korean • 대한민국',
      flagEmoji: '🇰🇷',
    ),
    LanguageModel(
      code: 'vi',
      name: 'Tiếng Việt',
      subtitle: 'Vietnamese • Việt Nam',
      flagEmoji: '🇻🇳',
    ),
    LanguageModel(
      code: 'fil',
      name: 'Filipino',
      subtitle: 'Filipino • Pilipinas',
      flagEmoji: '🇵🇭',
    ),
  ];

  List<LanguageModel> get languages {
    final raw = RemoteConfigService.getString(
      'list_language',
      defaultValue: _defaultListLanguage,
    );
    final codes = raw
        .split(',')
        .map((c) => c.trim().toLowerCase())
        .where((c) => c.isNotEmpty)
        .toList();
    if (codes.isEmpty) return allLanguages;

    final byCode = {for (final item in allLanguages) item.code: item};
    final ordered = codes
        .map((code) => byCode[code])
        .whereType<LanguageModel>()
        .toList();
    final remaining = allLanguages
        .where((item) => !codes.contains(item.code))
        .toList();
    return [...ordered, ...remaining];
  }

  bool get isFromSettings =>
      Get.arguments is Map && Get.arguments['fromSettings'] == true;
  bool get isFirstTimeFlow => !isFromSettings;

  Map<String, dynamic> get _screenConfig =>
      RemoteConfigService.getLanguageScreenConfig();

  String get confirmButtonType =>
      _screenConfig['confirm_button_type']?.toString() ?? 'done_button';
  bool get alwaysShowConfirmButton =>
      _screenConfig['always_show_confirm_button'] == true;
  bool get autoSelectDefault => _screenConfig['auto_select_default'] == true;
  String get defaultLanguageCode =>
      _screenConfig['default_language_code']?.toString() ?? 'en';
  bool get confirmButtonHandAnimation =>
      isFirstTimeFlow && _screenConfig['confirm_button_hand_animation'] == true;
  bool get languageItemHandAnimation =>
      isFirstTimeFlow && _screenConfig['language_item_hand_animation'] == true;

  bool get isConfirmEnabled => selectedCode.value.isNotEmpty;
  bool get showConfirmButton =>
      !isFirstTimeFlow || alwaysShowConfirmButton || isConfirmEnabled;
  bool get showItemHand => languageItemHandAnimation && !isConfirmEnabled;
  bool get showConfirmHand => confirmButtonHandAnimation && isConfirmEnabled;

  @override
  void onInit() {
    super.onInit();
    if (isFirstTimeFlow) {
      selectedCode.value = autoSelectDefault ? defaultLanguageCode : '';
    } else {
      selectedCode.value = Get.locale?.languageCode ?? 'en';
      _loadSavedLanguage();
    }
  }

  Future<void> _loadSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefSelectedLanguage);
    if (saved != null && saved.isNotEmpty) {
      selectedCode.value = saved;
    }
  }

  void selectLanguage(String code) {
    if (selectedCode.value != code) {
      selectedCode.value = code;
      adRefreshTick.value++;
    }
    LogEventManager.logClick(_analyticsScreen, 'select', {'language': code});
  }

  /// first_time_language_* on first launch, settings_language_* from Settings.
  String get _analyticsScreen => isFirstTimeFlow
      ? AnalyticsScreen.firstTimeLanguage
      : AnalyticsScreen.settingsLanguage;

  Future<void> onDoneTap() async {
    if (!isConfirmEnabled) return;
    LogEventManager.logClick(_analyticsScreen, 'done', {
      'language': selectedCode.value,
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefSelectedLanguage, selectedCode.value);
    await PrefService.setValue(PrefService.isLanguageDone, true);
    await Get.updateLocale(Locale(selectedCode.value));
    // Reminder notification texts are fixed when scheduled: schedule them
    // again so they arrive in the new language.
    NotificationService().rescheduleSavedReminders();
    final args = Get.arguments;
    final fromSettings = args is Map && args['fromSettings'] == true;
    ADService.showCtaForceAdIfEnabled(
      adLabel: fromSettings
          ? ADLabelKey.settingLanguage
          : ADLabelKey.languageScreen,
      onProceed: () => unawaited(_leave(fromSettings: fromSettings)),
    );
  }

  /// Leaves the Language screen once the app is back in front.
  ///
  /// After a force ad closes, Android brings the app back a moment later.
  /// Changing route before that (right after Get.updateLocale rebuilt the
  /// whole app) can leave the Navigator's internal tap blocker on, so nothing
  /// on the next screen reacts to taps until another route opens (e.g. the
  /// exit dialog). Waiting for resume + a frame, then one more rebuild after
  /// the route change, clears it.
  Future<void> _leave({required bool fromSettings}) async {
    await _waitUntilResumed();
    if (fromSettings) {
      Get.back();
    } else {
      Get.offAllNamed(AppRoutes.onboarding);
    }
    await _nextFrame();
    await Get.forceAppUpdate();
  }

  static Future<void> _waitUntilResumed() async {
    final binding = WidgetsBinding.instance;
    if (binding.lifecycleState != AppLifecycleState.resumed) {
      final resumed = Completer<void>();
      final listener = AppLifecycleListener(
        onResume: () {
          if (!resumed.isCompleted) resumed.complete();
        },
      );
      try {
        await resumed.future.timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
      } finally {
        listener.dispose();
      }
    }
    await _nextFrame();
  }

  static Future<void> _nextFrame() => WidgetsBinding.instance.endOfFrame
      .timeout(const Duration(milliseconds: 500), onTimeout: () {});
}
