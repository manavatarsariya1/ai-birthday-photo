class ADLabelKey {
  ADLabelKey._();

  // ── Global Core Placements ────────────────────────────────────────────────
  static const String openApp = "splash_start";
  static const String splashOpenApp = "splash_start";
  static const String splashFlow = "splash_flow";
  static const String backgroundOpenApp = "background_open_app";
  static const String appResume = "background_open_app";
  static const String exitAppBottomSheet = "exit_app_bottom_sheet";

  // ── Onboarding & Language ─────────────────────────────────────────────────
  static const String languageScreen = "language_screen";
  static const String settingLanguage = "setting_language";
  static const String settingsMiddleAd = "settings_middle_ad";
  static const String onboarding1 = "onboarding_1";
  static const String onboarding1NextPage = "onboarding_1_next_page";
  static const String onboarding2 = "onboarding_2";
  static const String onboarding2NextPage = "onboarding_2_next_page";
  static const String onboarding3 = "onboarding_3";
  static const String onboardingScreen = "onboarding_1";

  // ── Home & Navigation ─────────────────────────────────────────────────────
  static const String homeAboveToolsAd = "home_above_tools_ad";
  static const String homeBottom = "home_bottom";
  static const String homeToolTap = "home_tool_tap";
  static const String homeBottomNavTap = "home_bottom_nav_tap";
  static const String homeBanner = "home_bottom";
  static const String homeSectionNative = "home_above_tools_ad";
  static const String commonPaywallClose = "common_paywall_close";
  static const String removeWatermark = "remove_watermark";

  // ── Templates & Anniversary ───────────────────────────────────────────────
  static const String templateCategoryTap = "template_category_tap";
  static const String anniversaryCategoryTap = "anniversary_category_tap";

  // ── Caption Flow ──────────────────────────────────────────────────────────
  static const String captionDetailBottomAd = "caption_detail_bottom_ad";
  static const String captionSavedBottomAd = "caption_saved_bottom_ad";
  static const String captionToolTap = "caption_tool_tap";

  // ── Reminder Flow ─────────────────────────────────────────────────────────
  static const String reminderFabTap = "reminder_fab_tap";
  static const String reminderListMiddleAd = "reminder_list_middle_ad";
  static const String reminderDetailBottomAd = "reminder_detail_bottom_ad";

  /// "Save Reminder" (add and edit): interstitial, then back.
  static const String reminderSaveEditButtonAd = "reminder_save_edit_button_ad";

  // ── Age Calculator Flow ───────────────────────────────────────────────────
  static const String ageCalculateButtonTap = "age_calculate_button_tap";
  static const String ageCalculatorBottomAd = "age_calculator_bottom_ad";
  static const String ageResultBottomAd = "age_result_bottom_ad";

  // ── Creation Flow ─────────────────────────────────────────────────────────
  static const String creationListMiddleAd = "creation_list_middle_ad";
  static const String creationDetailBottomAd = "creation_detail_bottom_ad";

  // ── Photo Select Sheets ───────────────────────────────────────────────────
  static const String photoPhotoSelectSheet = "photo_photo_select_sheet";
  static const String videoPhotoSelectSheet = "video_photo_select_sheet";
  static const String cardPhotoSelectSheet = "card_photo_select_sheet";
  static const String anniPhotoSelectSheet = "anni_photo_select_sheet";

  // ── Generate / Regenerate Buttons ─────────────────────────────────────────
  static const String photoGenerateButton = "photo_generate_button";
  static const String photoRegenerateButton = "photo_regenerate_button";
  static const String videoGenerateButton = "video_generate_button";
  static const String videoRegenerateButton = "video_regenerate_button";
  static const String cardGenerateButton = "card_generate_button";
  static const String cardRegenerateButton = "card_regenerate_button";
  static const String anniGenerateButton = "anni_generate_button";
  static const String anniRegenerateButton = "anni_regenerate_button";

  // ── Generation / Result / Result Detail / Save ────────────────────────────
  static const String photoGenerationScreen = "photo_generation_screen";
  static const String videoGenerationScreen = "video_generation_screen";
  static const String cardGenerationScreen = "card_generation_screen";
  static const String anniGenerationScreen = "anni_generation_screen";

  static const String photoResultScreen = "photo_result_screen";
  static const String videoResultScreen = "video_result_screen";
  static const String cardResultScreen = "card_result_screen";
  static const String anniResultScreen = "anni_result_screen";

  static const String photoResultDetailScreen = "photo_result_detail_screen";
  static const String videoResultDetailScreen = "video_result_detail_screen";
  static const String cardResultDetailScreen = "card_result_detail_screen";
  static const String anniResultDetailScreen = "anni_result_detail_screen";

  static const String photoResultSaveButton = "photo_result_save_button";
  static const String videoResultSaveButton = "video_result_save_button";
  static const String cardResultSaveButton = "card_result_save_button";
  static const String anniResultSaveButton = "anni_result_save_button";

  // Save (to gallery) on the Creations detail screen.
  static const String photoCreationSaveButton = "photo_creation_save_button";
  static const String videoCreationSaveButton = "video_creation_save_button";
  static const String cardCreationSaveButton = "card_creation_save_button";
  static const String anniCreationSaveButton = "anni_creation_save_button";

  // ── Back / Home buttons ───────────────────────────────────────────────
  /// One interstitial block for the back / home buttons. Each button has its
  /// own key in the block's `buttons` map (enable / force_ad); the click
  /// counter and the gap are the common (global) ones.
  static const String backHomeButtonAd = "back_home_button_ad";

  static const String btnAgeCalculatorBack = "age_calculator_back";
  static const String btnAgeResultBack = "age_result_back";
  static const String btnReminderDetailBack = "reminder_detail_back";
  static const String btnReminderAddEditBack = "reminder_add_edit_back";
  static const String btnCaptionBack = "caption_back";
  static const String btnCaptionDetailBack = "caption_detail_back";
  static const String btnCreationBack = "creation_back";
  static const String btnCreationDetailBack = "creation_detail_back";
  static const String btnCreationDetailHome = "creation_detail_home";
  static const String btnTransactionsBack = "transactions_back";
  static const String btnCardFormBack = "card_form_back";
  static const String btnCropBack = "crop_back";

  /// Flow prefix (photo / video / anni / card) + suffix, e.g.
  /// `photo_result_back`, `card_share_home`.
  static String flowButton(String flow, String suffix) => "${flow}_$suffix";

  // ── Uninstall Flow ────────────────────────────────────────────────────────
  static const String uninstallRetentionNative = "uninstall_retention_native";
  static const String uninstallReasonNative = "uninstall_reason_native";
  static const String uninstallThankYouNative = "uninstall_thank_you_native";
}
