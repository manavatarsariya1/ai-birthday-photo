/// Screen keys for analytics. Each key produces:
///   `{key}_view`        — when the screen opens (initState)
///   `{key}_back_click`  — when the user goes back (button or system)
///
/// Keep keys short, lowercase and snake_case: Firebase event names are
/// limited to 40 characters, and `_back_click` takes 11 of them.
abstract final class AnalyticsScreen {
  // ── Launch ──────────────────────────────────────────────────────────────
  static const String splash = 'splash';
  static const String firstTimeLanguage = 'first_time_language';
  static const String settingsLanguage = 'settings_language';

  /// Onboarding uses the page number: `onboarding_1`, `onboarding_2`, …
  static String onboardingPage(int pageNumber) => 'onboarding_$pageNumber';

  // ── Home & tabs ─────────────────────────────────────────────────────────
  static const String home = 'home';
  static const String templates = 'templates';
  static const String reminders = 'reminders';
  static const String settings = 'settings';

  // ── Creation flows ──────────────────────────────────────────────────────
  static const String caption = 'caption';
  static const String captionDetail = 'caption_detail';
  static const String anniversary = 'anniversary';
  static const String addCardDetails = 'add_card_details';
  static const String cardGenerating = 'card_generating';
  static const String cardResult = 'card_result';
  static const String cardFullPreview = 'card_full_preview';
  static const String inAppCamera = 'in_app_camera';
  static const String crop = 'crop';
  static const String generation = 'generation';
  static const String result = 'result';
  static const String resultPreview = 'result_preview';
  static const String savedMedia = 'saved_media';
  static const String reportProblem = 'report_problem';
  static const String creation = 'creation';
  static const String creationPreview = 'creation_preview';

  // ── Tools ───────────────────────────────────────────────────────────────
  static const String addReminder = 'add_reminder';
  static const String reminderDetail = 'reminder_detail';
  static const String ageCalculator = 'age_calculator';
  static const String ageResult = 'age_result';

  // ── Account & settings ──────────────────────────────────────────────────
  static const String paywall = 'paywall';
  static const String coinPaywall = 'coin_paywall';
  static const String feedback = 'feedback';
  static const String transactions = 'transactions';

  // ── System ──────────────────────────────────────────────────────────────
  static const String noInternet = 'no_internet';
  static const String uninstallRetention = 'uninstall_retention';
  static const String uninstallReason = 'uninstall_reason';
  static const String uninstallThankYou = 'uninstall_thank_you';
}
