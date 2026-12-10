import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../data/models/home_models.dart';
import '../../data/models/home_sections_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/api_service.dart';
import '../../services/guest_login_service.dart';
import '../../services/log_event_manager.dart';
import '../../services/notification_service.dart';
import '../../services/paywall_flow_service.dart';
import '../../services/rate_us_service.dart';
import '../../services/shortcut_service.dart';
import '../../theme/app_colors.dart';
import '../../ui/anniversary/anniversary_screen.dart';
import '../../ui/caption/caption_screen.dart';
import '../../utils/common_app_sheets.dart';
import '../../utils/pref_service.dart';
import '../../ui/reminders/reminder_detail_screen.dart';
import '../reminders/reminders_controller.dart';
import '../templates/templates_controller.dart';

/// Pending home destination used when navigating via [Get.offAllNamed].
/// HomeController is recreated on that navigation, so tab/type must be
/// applied in [HomeController.onInit] from this intent.
class HomeLaunchIntent {
  static int? tabIndex;
  static int? templateTypeIndex;
  static bool openAgeCalculator = false;

  static void set({int? tab, int? templateType, bool ageCalculator = false}) {
    tabIndex = tab;
    templateTypeIndex = templateType;
    openAgeCalculator = ageCalculator;
  }

  static void clear() {
    tabIndex = null;
    templateTypeIndex = null;
    openAgeCalculator = false;
  }
}

class HomeController extends GetxController {
  final RxInt selectedTabIndex = 0.obs;
  final RxInt coinsCount = 0.obs;

  // Dynamic Home Sections from API
  final RxBool isLoadingHomeSections = true.obs;
  final RxString heroPhotoUrl = ''.obs;
  final RxString heroVideoUrl = ''.obs;
  final RxString heroPhotoTitle = 'Birthday Photo'.obs;
  final RxString heroVideoTitle = 'Birthday Video'.obs;
  final RxString trendingSectionTitle = ''.obs;
  final RxList<TrendingTemplateModel> dynamicTrendingTemplates =
      <TrendingTemplateModel>[].obs;
  final RxList<HomeDisplaySectionModel> homeSectionsList =
      <HomeDisplaySectionModel>[].obs;
  final RxBool isLoadingMoreHomeSections = false.obs;
  int _homePage = 1;
  bool _hasNextHomePage = false;

  List<CelebrationToolModel> get tools => [
    CelebrationToolModel(
      id: 'caption',
      title: AppStrings.toolCaption,
      subtitle: AppStrings.toolCaptionSub,
      iconPath: AppAssets.icHomeCaption,
      bgColor: AppColors.toolPinkBg,
      iconGradient: AppColors.toolPinkGradient,
    ),
    CelebrationToolModel(
      id: 'reminder',
      title: AppStrings.toolReminder,
      subtitle: AppStrings.toolReminderSub,
      iconPath: AppAssets.icHomeReminder,
      bgColor: AppColors.toolGreenBg,
      iconGradient: AppColors.toolGreenGradient,
    ),
    CelebrationToolModel(
      id: 'age_calc',
      title: AppStrings.toolAgeCalc,
      subtitle: AppStrings.toolAgeCalcSub,
      iconPath: AppAssets.icHomeCalc,
      bgColor: AppColors.toolBlueBg,
      iconGradient: AppColors.toolBlueGradient,
    ),
    CelebrationToolModel(
      id: 'anniversary',
      title: AppStrings.toolAnniversary,
      subtitle: AppStrings.toolAnniversarySub,
      iconPath: AppAssets.icHomeAnniversary,
      bgColor: AppColors.toolPeachBg,
      iconGradient: AppColors.toolPeachGradient,
    ),
    CelebrationToolModel(
      id: 'card_maker',
      title: AppStrings.toolCardMaker,
      subtitle: AppStrings.toolCardMakerSub,
      iconPath: AppAssets.icHomeCardMaker,
      bgColor: AppColors.toolPurpleBg,
      iconGradient: AppColors.toolPurpleGradient,
    ),
    CelebrationToolModel(
      id: 'creations',
      title: AppStrings.toolCreations,
      subtitle: AppStrings.toolCreationsSub,
      iconPath: AppAssets.icHomeCreations,
      bgColor: AppColors.toolCyanBg,
      iconGradient: AppColors.toolCyanGradient,
    ),
  ];

  final List<TrendingTemplateModel> trendingTemplates = const [
    TrendingTemplateModel(
      id: 'glam_birthday',
      title: 'Glam Birthday',
      imagePath: AppAssets.sampleTemplate,
    ),
    TrendingTemplateModel(
      id: 'kids_birthday',
      title: "Kid's Birthday",
      imagePath: AppAssets.sampleTemplate,
    ),
    TrendingTemplateModel(
      id: 'floral_birthday',
      title: 'Floral Birthday',
      imagePath: AppAssets.sampleTemplate,
    ),
  ];

  List<UpcomingBirthdayModel> get upcomingBirthdays {
    final remindersCtrl = Get.isRegistered<RemindersController>()
        ? Get.find<RemindersController>()
        : Get.put(RemindersController());
    final list =
        remindersCtrl.reminders.where((r) => r.daysUntil <= 30).toList()
          ..sort((a, b) => a.daysUntil.compareTo(b.daysUntil));
    return list
        .take(5)
        .map(
          (r) => UpcomingBirthdayModel(
            id: r.id,
            initials: r.initials,
            title: r.displayTitle,
            subtitle: r.displaySubtitle,
            avatarColor: r.avatarColor,
            isToday: r.daysUntil == 0,
            photoPath: r.photoPath,
          ),
        )
        .toList();
  }

  @override
  void onInit() {
    super.onInit();
    coinsCount.value = PrefService.getInt(PrefService.userCredits);
    _applyLaunchIntent();
    _fetchHomeSections();
    Future.microtask(ShortcutService.init);
    _checkReminderPermissions();
    RateUsService.scheduleHomeSessionPrompt();
  }

  void _applyLaunchIntent() {
    final tab = HomeLaunchIntent.tabIndex;
    final type = HomeLaunchIntent.templateTypeIndex;
    final openAge = HomeLaunchIntent.openAgeCalculator;
    HomeLaunchIntent.clear();

    if (type != null) {
      if (Get.isRegistered<TemplatesController>()) {
        final templates = Get.find<TemplatesController>();
        if (templates.selectedTypeIndex.value != type) {
          templates.onTypeChanged(type);
        }
      } else {
        final templates = TemplatesController();
        templates.selectedTypeIndex.value = type;
        Get.put(templates);
      }
    }

    if (tab != null) {
      selectedTabIndex.value = tab;
    }

    if (openAge) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Get.toNamed(AppRoutes.ageCalculator);
      });
    }
  }

  /// Notifications first, then "Alarms & reminders" (exact time).
  Future<void> _checkReminderPermissions() async {
    await _checkNotificationPermission();
    await _checkExactAlarmPermission();
  }

  /// Exact alarms are off by default on Android 14+, which makes reminders
  /// arrive late. Ask on Home (at most once every 3 days while it is off),
  /// and re-schedule saved reminders once it is allowed.
  Future<void> _checkExactAlarmPermission() async {
    if (!Platform.isAndroid) return;
    final service = NotificationService();
    if (await service.canScheduleExactAlarms()) {
      // Allowed (maybe from Settings): make sure every reminder is exact.
      unawaited(service.rescheduleSavedReminders());
      return;
    }
    // Only useful once notifications themselves are allowed.
    if (!(await Permission.notification.status).isGranted) return;

    const askEvery = Duration(days: 3);
    final now = DateTime.now().millisecondsSinceEpoch;
    final lastAsk = PrefService.getInt(PrefService.lastExactAlarmAskMs);
    if (now - lastAsk < askEvery.inMilliseconds) return;

    await Future.delayed(const Duration(milliseconds: 800));
    // Don't stack on top of another sheet (e.g. the notification one).
    if (Get.isBottomSheetOpen ?? false) return;
    await PrefService.setValue(PrefService.lastExactAlarmAskMs, now);

    CommonAppSheets.showExactAlarmPermission(
      onAllow: () async {
        final granted = await service.requestExactAlarmPermission();
        LogEventManager.logEvent(
          granted ? 'exact_alarm_granted' : 'exact_alarm_denied',
        );
        if (granted) await service.rescheduleSavedReminders();
      },
    );
  }

  /// One prompt at a time: our "Stay Updated" sheet first; the system
  /// permission dialog opens only when the user taps "Allow Notification".
  /// Returns once the user has answered, so the "Alarms & reminders" sheet
  /// never opens behind (or together with) the notification prompt.
  Future<void> _checkNotificationPermission() async {
    if (PrefService.getBool(PrefService.hasAskedNotification)) return;
    final status = await Permission.notification.status;
    if (status.isGranted) return;
    await PrefService.setValue(PrefService.hasAskedNotification, true);
    await Future.delayed(const Duration(milliseconds: 800));

    final answered = Completer<void>();
    var allowTapped = false;
    await CommonAppSheets.showNotificationPermission(
      onAllow: () async {
        allowTapped = true;
        try {
          final result = await Permission.notification.request();
          LogEventManager.logEvent('home_notification_permission', {
            'result': result.isGranted
                ? 'allowed'
                : result.isPermanentlyDenied
                ? 'permanently_denied'
                : 'denied',
          });
          if (result.isPermanentlyDenied) await openAppSettings();
        } finally {
          if (!answered.isCompleted) answered.complete();
        }
      },
    );
    // Sheet closed: wait for the system dialog only if "Allow" was tapped
    // ("Not now" / close / swipe down skip it).
    if (allowTapped) await answered.future;
  }

  Future<void> refreshHomeSections() async {
    final token = PrefService.getString(PrefService.accessToken);
    if (token.isEmpty) {
      await _performGuestLogin();
    }
    await Future.wait([_fetchHomeSections(), fetchCredits()]);
  }

  Future<void> _performGuestLogin() async {
    // Same body as the splash login (deviceId, adSource, countryCode, ...).
    final data = await GuestLoginService.login();
    if (data != null) coinsCount.value = data.credits;
  }

  Future<void> fetchCredits() async {
    try {
      final response = await ApiService.get(url: '${baseUrl}credits/me');
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == true && decoded['data'] is Map) {
          final credits =
              (decoded['data']['credits'] as num?)?.toInt() ?? coinsCount.value;
          coinsCount.value = credits;
          await PrefService.setValue(PrefService.userCredits, credits);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Fetch credits error: $e');
      }
    }
  }

  Future<void> loadMoreHomeSections() => _fetchHomeSections(loadMore: true);

  Future<void> _fetchHomeSections({bool loadMore = false}) async {
    if (loadMore) {
      if (isLoadingMoreHomeSections.value || !_hasNextHomePage) return;
      _homePage++;
      isLoadingMoreHomeSections.value = true;
    } else {
      _homePage = 1;
      final hasCached =
          homeSectionsList.isNotEmpty ||
          dynamicTrendingTemplates.isNotEmpty ||
          heroPhotoUrl.value.isNotEmpty;
      if (!hasCached) {
        isLoadingHomeSections.value = true;
      }
    }
    try {
      final response = await ApiService.get(
        url: '${baseUrl}home-sections/app?page=$_homePage&limit=10',
      );
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final meta = decoded['meta'] as Map<String, dynamic>?;
        if (meta != null) {
          final page = (meta['page'] as num?)?.toInt() ?? _homePage;
          final totalPages = (meta['totalPages'] as num?)?.toInt() ?? 1;
          _hasNextHomePage = meta['hasNextPage'] == true || page < totalPages;
        } else {
          _hasNextHomePage = false;
        }
        final parsed = HomeSectionsResponse.fromJson(decoded);
        if (!parsed.success || parsed.data.isEmpty) return;

        final List<HomeDisplaySectionModel> newSections = [];
        for (final section in parsed.data) {
          final lowerTitle = section.title.toLowerCase();
          if (lowerTitle.contains('hero')) {
            for (final item in section.items) {
              if (item.name.toLowerCase().contains('video')) {
                if (item.name.isNotEmpty) heroVideoTitle.value = item.name;
                final url = item.videoSquare;
                if (url != null && url.isNotEmpty) {
                  heroVideoUrl.value = url;
                }
              } else {
                if (item.name.isNotEmpty) heroPhotoTitle.value = item.name;
                final url = item.imgSquare;
                if (url != null && url.isNotEmpty) {
                  heroPhotoUrl.value = url;
                }
              }
            }
          } else if (section.items.isNotEmpty) {
            final mappedItems = section.items
                .map(
                  (item) => TrendingTemplateModel(
                    id: item.id,
                    title: item.name,
                    imagePath:
                        (item.imgSquare != null && item.imgSquare!.isNotEmpty)
                        ? item.imgSquare!
                        : AppAssets.sampleTemplate,
                    type: item.type,
                  ),
                )
                .toList();
            newSections.add(
              HomeDisplaySectionModel(
                id: section.id,
                title: section.title,
                categoryId: section.categoryId,
                items: mappedItems,
              ),
            );
          }
        }

        if (loadMore) {
          homeSectionsList.addAll(newSections);
        } else {
          homeSectionsList.assignAll(newSections);
          if (newSections.isNotEmpty) {
            trendingSectionTitle.value = newSections.first.title;
            dynamicTrendingTemplates.assignAll(newSections.first.items);
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Home sections error: $e');
      }
    } finally {
      isLoadingHomeSections.value = false;
      isLoadingMoreHomeSections.value = false;
    }
  }

  /// [fromTap] is false when code switches the tab (e.g. system back
  /// returning to Home), so that is not counted as a click.
  void onTabChanged(int index, {bool fromTap = true}) {
    if (selectedTabIndex.value == index) return;
    if (fromTap) {
      LogEventManager.logEvent('home_bottom_tab_click', {'index': index});
    }
    ADService.showInterstitialOnCondition(
      adLabel: ADLabelKey.homeBottomNavTap,
      onProceed: () {
        if (index == 1 && selectedTabIndex.value != 1) {
          if (Get.isRegistered<TemplatesController>()) {
            final templatesCtrl = Get.find<TemplatesController>();
            templatesCtrl.onTypeChanged(0);
            templatesCtrl.resetToFirstCategory();
          }
        }
        selectedTabIndex.value = index;
      },
    );
  }

  void onPremiumTap() {
    LogEventManager.logEvent('home_premium_click');
    PaywallFlowService.openInApp();
  }

  void onCoinsTap() {
    LogEventManager.logEvent('home_coins_click');
    PaywallFlowService.openForCoins(entry: 'coin_icon');
  }

  void onBirthdayPhotoTap() {
    LogEventManager.logEvent('home_birthday_photo_click');
    final templatesCtrl = Get.isRegistered<TemplatesController>()
        ? Get.find<TemplatesController>()
        : Get.put(TemplatesController());
    templatesCtrl.onTypeChanged(0);
    selectedTabIndex.value = 1;
  }

  void onBirthdayVideoTap() {
    LogEventManager.logEvent('home_birthday_video_click');
    final templatesCtrl = Get.isRegistered<TemplatesController>()
        ? Get.find<TemplatesController>()
        : Get.put(TemplatesController());
    templatesCtrl.onTypeChanged(1);
    selectedTabIndex.value = 1;
  }

  void onToolTap(String toolId) {
    LogEventManager.logEvent('home_tool_click', {'tool': toolId});
    ADService.showInterstitialOnCondition(
      adLabel: ADLabelKey.homeToolTap,
      onProceed: () {
        if (toolId == 'caption') {
          Get.to(() => const CaptionScreen());
        } else if (toolId == 'reminder') {
          selectedTabIndex.value = 2;
        } else if (toolId == 'age_calc') {
          Get.toNamed(AppRoutes.ageCalculator);
        } else if (toolId == 'anniversary') {
          Get.to(() => const AnniversaryScreen());
        } else if (toolId == 'creations') {
          Get.toNamed(AppRoutes.creation);
        } else if (toolId == 'card_maker') {
          final templatesCtrl = Get.isRegistered<TemplatesController>()
              ? Get.find<TemplatesController>()
              : Get.put(TemplatesController());
          templatesCtrl.onTypeChanged(2);
          selectedTabIndex.value = 1;
        }
      },
    );
  }

  void onTemplateTap(String templateId, {String type = 'photo'}) {
    LogEventManager.logEvent('home_template_click', {
      'template': templateId,
      'type': type,
    });
    final templatesCtrl = Get.isRegistered<TemplatesController>()
        ? Get.find<TemplatesController>()
        : Get.put(TemplatesController());
    templatesCtrl.selectTypeAndCategory(type, templateId);
    selectedTabIndex.value = 1;
  }

  void onViewAllTemplatesTap() {
    LogEventManager.logEvent('home_view_all_templates_click');
    final templatesCtrl = Get.isRegistered<TemplatesController>()
        ? Get.find<TemplatesController>()
        : Get.put(TemplatesController());
    templatesCtrl.onTypeChanged(0);
    templatesCtrl.resetToFirstCategory();
    selectedTabIndex.value = 1;
  }

  RemindersController get _remindersCtrl =>
      Get.isRegistered<RemindersController>()
      ? Get.find<RemindersController>()
      : Get.put(RemindersController());

  /// Upcoming Events header shows "+ Add New" until the first reminder is
  /// saved, then "View All".
  bool get hasAnyReminder => _remindersCtrl.reminders.isNotEmpty;

  /// "+ Add New" next to Upcoming Events → Add Reminder screen.
  void onUpcomingAddTap() {
    LogEventManager.logEvent('home_upcoming_events_add_click');
    _remindersCtrl.openAddReminder();
  }

  /// "View All" next to Upcoming Events → Reminders tab.
  void onUpcomingViewAllTap() {
    LogEventManager.logEvent('home_upcoming_events_view_all_click', {
      'upcoming_count': upcomingBirthdays.length,
    });
    selectedTabIndex.value = 2;
  }

  void onWishTap(String id) {
    LogEventManager.logEvent('home_wish_click', {'id': id});
    if (Get.isRegistered<RemindersController>()) {
      final remindersCtrl = Get.find<RemindersController>();
      final idx = remindersCtrl.reminders.indexWhere((r) => r.id == id);
      if (idx != -1) {
        Get.to(() => const ReminderDetailScreen(), arguments: id);
        return;
      }
    }
    selectedTabIndex.value = 2;
  }
}
