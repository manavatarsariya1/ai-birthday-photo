import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../constant/app_constant.dart';
import '../controllers/settings/settings_controller.dart';
import '../data/models/rate_us_config_model.dart';
import '../utils/pref_service.dart';
import '../utils/rate_us_sheet.dart';
import 'ad_service/ad_services.dart';
import 'remote_config_service.dart';

class RateUsService {
  RateUsService._();

  static bool _homeSessionScheduled = false;
  static bool _isShowing = false;

  static RateUsConfig get _config => RemoteConfigService.getRateUsConfig();

  static bool get _hasHighRated =>
      PrefService.getBool(PrefService.rateUsHasHighRated);

  static bool get _hasLowRated =>
      PrefService.getBool(PrefService.rateUsHasLowRated);

  /// Master + repeat gates used by automatic prompts.
  static bool canShowAutomaticPrompt() {
    final config = _config;
    if (!config.enabled) return false;
    if (_hasHighRated && !config.repeatAfterHighRating) return false;
    if (_hasLowRated && !config.repeatAfterLowRating) return false;
    if (_isShowing) return false;
    if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) return false;
    return true;
  }

  /// Home: after delay, maybe show for current app-open (session) count.
  static void scheduleHomeSessionPrompt() {
    if (_homeSessionScheduled) return;
    _homeSessionScheduled = true;

    final config = _config;
    if (!config.enabled || !config.sessionTriggerCountsShow) {
      if (kDebugMode) {
        debugPrint(
          '⭐ [RateUs] session prompt skipped '
          'enabled=${config.enabled} show=${config.sessionTriggerCountsShow}',
        );
      }
      return;
    }

    Future.delayed(Duration(milliseconds: config.showOnHomeDelayMs), () {
      maybeShowForSession();
    });
  }

  static Future<void> maybeShowForSession() async {
    final config = _config;
    if (!config.enabled || !config.sessionTriggerCountsShow) return;

    final sessionCount = PrefService.getInt(
      PrefService.appOpenCount,
      defaultValue: 1,
    );
    final match = RateUsConfig.matchesCount(
      count: sessionCount,
      triggers: config.sessionTriggerCounts,
      repeatInterval: config.sessionRepeatInterval,
    );
    if (kDebugMode) {
      debugPrint(
        '⭐ [RateUs] session check count=$sessionCount match=$match '
        'triggers=${config.sessionTriggerCounts} '
        'interval=${config.sessionRepeatInterval}',
      );
    }
    if (!match) return;

    // Retry briefly if another sheet/dialog is open (e.g. notification).
    for (var i = 0; i < 6; i++) {
      if (!config.enabled || !config.sessionTriggerCountsShow) return;
      if (_hasHighRated && !config.repeatAfterHighRating) return;
      if (_hasLowRated && !config.repeatAfterLowRating) return;
      if (_isShowing) return;

      final blocked = Get.isBottomSheetOpen == true || Get.isDialogOpen == true;
      if (!blocked) {
        await show(source: RateUsSheetSource.session);
        return;
      }
      await Future.delayed(const Duration(milliseconds: 700));
    }
  }

  /// Save that must not show the sheet (already asked on this result):
  /// keeps the save counter right.
  static Future<void> countSaveOnly() async {
    final next = PrefService.getInt(PrefService.rateUsSaveCount) + 1;
    await PrefService.setValue(PrefService.rateUsSaveCount, next);
  }

  /// Call after a successful creation save. Increments save counter.
  static Future<void> maybeShowForSave() async {
    final config = _config;
    final next = PrefService.getInt(PrefService.rateUsSaveCount) + 1;
    await PrefService.setValue(PrefService.rateUsSaveCount, next);

    if (!config.enabled || !config.saveTriggerCountsShow) {
      if (kDebugMode) {
        debugPrint(
          '⭐ [RateUs] save prompt skipped count=$next '
          'enabled=${config.enabled} show=${config.saveTriggerCountsShow}',
        );
      }
      return;
    }
    if (!canShowAutomaticPrompt()) return;

    final match = RateUsConfig.matchesCount(
      count: next,
      triggers: config.saveTriggerCounts,
      repeatInterval: config.saveRepeatInterval,
    );
    if (kDebugMode) {
      debugPrint(
        '⭐ [RateUs] save check count=$next match=$match '
        'triggers=${config.saveTriggerCounts} '
        'interval=${config.saveRepeatInterval}',
      );
    }
    if (!match) return;
    await show(source: RateUsSheetSource.save);
  }

  /// Like on result: every like when `like_photo_show` is true (no counters).
  static Future<void> maybeShowForLike() async {
    final config = _config;
    if (!config.enabled || !config.likePhotoShow) {
      if (kDebugMode) {
        debugPrint(
          '⭐ [RateUs] like prompt skipped '
          'enabled=${config.enabled} likeShow=${config.likePhotoShow}',
        );
      }
      return;
    }
    if (!canShowAutomaticPrompt()) return;
    await show(source: RateUsSheetSource.result);
  }

  /// Result screen of a finished generation (new job: Generate,
  /// Regenerate, More like this, Try again, or opened from the "ready"
  /// notification). Each job counts once; shows the sheet when the count
  /// matches `generation_trigger_counts` / `generation_repeat_interval`,
  /// after `show_on_result_delay_ms`, never over a full-screen ad.
  ///
  /// [isStillVisible]: false once the user left the result screen (then
  /// nothing shows). Returns true when the sheet was shown.
  static Future<bool> maybeShowForGeneration({
    required String jobId,
    required bool Function() isStillVisible,
  }) async {
    if (jobId.isEmpty) return false;
    final config = _config;
    if (!config.enabled || !config.generationTriggerCountsShow) {
      if (kDebugMode) {
        debugPrint(
          '⭐ [RateUs] generation prompt skipped '
          'enabled=${config.enabled} '
          'show=${config.generationTriggerCountsShow}',
        );
      }
      return false;
    }

    // Count this job once (back / reopen of the same result: no count).
    final counted = List<String>.from(
      PrefService.getStringList(PrefService.rateUsCountedJobIds),
    );
    if (counted.contains(jobId)) return false;
    counted.add(jobId);
    if (counted.length > 50) counted.removeRange(0, counted.length - 50);
    await PrefService.setValue(PrefService.rateUsCountedJobIds, counted);
    final next = PrefService.getInt(PrefService.rateUsGenerationCount) + 1;
    await PrefService.setValue(PrefService.rateUsGenerationCount, next);

    final match = RateUsConfig.matchesCount(
      count: next,
      triggers: config.generationTriggerCounts,
      repeatInterval: config.generationRepeatInterval,
    );
    if (kDebugMode) {
      debugPrint(
        '⭐ [RateUs] generation check count=$next match=$match '
        'triggers=${config.generationTriggerCounts} '
        'interval=${config.generationRepeatInterval}',
      );
    }
    if (!match) return false;

    // Let the user see the result first.
    await Future.delayed(Duration(milliseconds: config.showOnResultDelayMs));

    // Wait (up to ~30 s) while an ad / other sheet / dialog is on screen.
    for (var i = 0; i < 60; i++) {
      if (!isStillVisible()) return false;
      final blocked =
          ADService.isAnyFullScreenAdShowing ||
          Get.isBottomSheetOpen == true ||
          Get.isDialogOpen == true;
      if (!blocked) break;
      await Future.delayed(const Duration(milliseconds: 500));
    }
    if (!isStillVisible() || !canShowAutomaticPrompt()) return false;
    if (ADService.isAnyFullScreenAdShowing) return false;
    await show(source: RateUsSheetSource.generation);
    return true;
  }

  static Future<void> show({
    RateUsSheetSource source = RateUsSheetSource.settings,
  }) async {
    if (_isShowing) return;
    // Settings is user-initiated and always allowed.
    if (source != RateUsSheetSource.settings && !canShowAutomaticPrompt()) {
      return;
    }

    _isShowing = true;
    try {
      await RateUsSheet.show(
        source: source,
        onSubmitted: handleRatingSubmitted,
        highRatingThreshold: _config.highRatingThreshold,
      );
    } finally {
      _isShowing = false;
    }
  }

  /// Called when user taps Rate App in the sheet.
  static Future<void> handleRatingSubmitted(int stars) async {
    final config = _config;
    final isHigh = stars >= config.highRatingThreshold;

    if (isHigh) {
      await PrefService.setValue(PrefService.rateUsHasHighRated, true);
      await _runAction(config.highRatingAction);
    } else {
      await PrefService.setValue(PrefService.rateUsHasLowRated, true);
      await _runAction(config.lowRatingAction);
    }
  }

  static Future<void> _runAction(String action) async {
    final normalized = action.trim().toLowerCase();
    if (normalized == 'store' ||
        normalized == 'play_store' ||
        normalized == 'app_store') {
      await _openStore();
      return;
    }
    if (normalized == 'feedback') {
      _openFeedback();
      return;
    }
    if (kDebugMode) {
      debugPrint('⭐ [RateUs] unknown action "$action"');
    }
  }

  static Future<void> _openStore() async {
    final opened = await openStoreListing();
    if (!opened && kDebugMode) debugPrint('⭐ [RateUs] store launch failed');
  }

  static void _openFeedback() {
    final controller = Get.isRegistered<SettingsController>()
        ? Get.find<SettingsController>()
        : Get.put(SettingsController());
    controller.openFeedback(fromResult: true);
  }
}
