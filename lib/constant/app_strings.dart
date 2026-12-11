import 'package:get/get.dart';
import '../localization/tr_args.dart';

class AppStrings {
  AppStrings._();

  /// App name: the same in every language (never translated).
  static const String appName = 'Birthday Photo & Video Maker';
  static String get ad => 'ad'.tr;
  static String get continueText => 'continue'.tr;
  static String get getStarted => 'getStarted'.tr;
  static String get next => 'next'.tr;
  static String get skip => 'skip'.tr;
  static String get save => 'save'.tr;
  static String get submit => 'submit'.tr;
  static String get cancel => 'cancel'.tr;
  static String get delete => 'delete'.tr;
  static String get retry => 'retry'.tr;
  static String get exitAppTitle => 'exitAppTitle'.tr;
  static String get exitAppDescription => 'exitAppDescription'.tr;
  static String get yes => 'yes'.tr;
  static String get no => 'no'.tr;
  static String get exit => 'exit'.tr;
  static String get noInternet => 'noInternet'.tr;
  static String get noInternetConnection => 'noInternetConnection'.tr;
  static String get noInternetDesc => 'noInternetDesc'.tr;
  static String get stillNoInternet => 'stillNoInternet'.tr;
  static String get tryAgain => 'tryAgain'.tr;
  static String get goBack => 'goBack'.tr;
  static String get generationFailed => 'generationFailed'.tr;
  static String get somethingWentWrong => 'somethingWentWrong'.tr;
  static String get loadingAd => 'loadingAd'.tr;
  static String get pleaseWait => 'pleaseWait'.tr;
  static String get leaveAlready => 'leaveAlready'.tr;
  static String get leaveAlreadyDesc => 'leaveAlreadyDesc'.tr;
  static String get continueCreating => 'continueCreating'.tr;
  static String get highResolutionRenderingWaitingInQueue =>
      'highResolutionRenderingWaitingInQueue'.tr;

  // ── Splash Screen ─────────────────────────────────────────
  // Splash shows the app name in two lines: "Birthday" + "Photo & Video
  // Maker". Not translated (it's the app name).
  static const String splashTitle = 'Birthday';
  static const String splashSubtitle = 'Photo & Video Maker';
  static String get initializingEngine => 'initializingEngine'.tr;

  // ── Language Screen ───────────────────────────────────────
  static String get chooseYour => 'chooseYour'.tr;
  static String get language => 'language'.tr;
  static String get languageSubtitle => 'languageSubtitle'.tr;
  static String get done => 'done'.tr;

  // ── Onboarding Screens ────────────────────────────────────
  static String get onboarding1TitlePrefix => 'onboarding1TitlePrefix'.tr;
  static String get onboarding1TitleHighlight => 'onboarding1TitleHighlight'.tr;
  static String get onboarding1TitleSuffix => 'onboarding1TitleSuffix'.tr;
  static String get onboarding1Desc => 'onboarding1Desc'.tr;

  static String get onboarding2TitlePrefix => 'onboarding2TitlePrefix'.tr;
  static String get onboarding2TitleHighlight => 'onboarding2TitleHighlight'.tr;
  static String get onboarding2TitleSuffix => 'onboarding2TitleSuffix'.tr;
  static String get onboarding2Desc => 'onboarding2Desc'.tr;

  static String get onboarding3TitlePrefix => 'onboarding3TitlePrefix'.tr;
  static String get onboarding3TitleHighlight => 'onboarding3TitleHighlight'.tr;
  static String get onboarding3Desc => 'onboarding3Desc'.tr;

  // ── Paywall Screen ────────────────────────────────────────
  static String get unlockYour => 'unlockYour'.tr;
  static String get birthdayWord => 'birthdayWord'.tr;
  static String get magic => 'magic'.tr;
  static String get paywallSubtitle => 'paywallSubtitle'.tr;
  static String get birthdayImage => 'birthdayImage'.tr;
  static String get birthdayVideo => 'birthdayVideo'.tr;
  static String get birthdayCaption => 'birthdayCaption'.tr;
  static String get anniversaryMoment => 'anniversaryMoment'.tr;
  static String get paywallFeature1 => 'paywallFeature1'.tr;
  static String get paywallFeature2 => 'paywallFeature2'.tr;
  static String get paywallFeature3 => 'paywallFeature3'.tr;
  static String get paywallFeature4 => 'paywallFeature4'.tr;
  static String get yearly => 'yearly'.tr;
  static String get monthly => 'monthly'.tr;
  static String get weekly => 'weekly'.tr;
  static String get perYear => 'perYear'.tr;
  static String get perMonth => 'perMonth'.tr;
  static String get perWeek => 'perWeek'.tr;
  static String get credits1200 => 'credits1200'.tr;
  static String get credits600 => 'credits600'.tr;
  static String get credits200 => 'credits200'.tr;
  static String get off50 => 'off50'.tr;
  static String get off30 => 'off30'.tr;
  static String get autoRenewable => 'autoRenewable'.tr;
  static String get restore => 'restore'.tr;
  static String get restorePurchase => 'restorePurchase'.tr;
  static String get termsOfUse => 'termsOfUse'.tr;
  static String get privacyPolicy => 'privacyPolicy'.tr;

  // ── Home Screen ───────────────────────────────────────────
  static const String homeTitle = appName;
  static String get homeSubtitle => 'homeSubtitle'.tr;
  static String get celebrationTools => 'celebrationTools'.tr;
  static String get toolCaption => 'toolCaption'.tr;
  static String get toolCaptionSub => 'toolCaptionSub'.tr;
  static String get toolReminder => 'toolReminder'.tr;
  static String get toolReminderSub => 'toolReminderSub'.tr;
  static String get toolAgeCalc => 'toolAgeCalc'.tr;
  static String get toolAgeCalcSub => 'toolAgeCalcSub'.tr;
  static String get toolAnniversary => 'toolAnniversary'.tr;
  static String get toolAnniversarySub => 'toolAnniversarySub'.tr;
  static String get toolCardMaker => 'toolCardMaker'.tr;
  static String get toolCardMakerSub => 'toolCardMakerSub'.tr;
  static String get toolCreations => 'toolCreations'.tr;
  static String get toolCreationsSub => 'toolCreationsSub'.tr;
  static String get trendingTemplates => 'trendingTemplates'.tr;
  static String get viewAll => 'viewAll'.tr;
  static String get upcomingEvents => 'upcomingEvents'.tr;
  static String get noUpcomingEventsThisMonth => 'noUpcomingEventsThisMonth'.tr;
  static String get upcomingBirthdays => 'upcomingBirthdays'.tr;
  static String get addNew => 'addNew'.tr;
  static String get wishLabel => 'wishLabel'.tr;
  static String get navHome => 'navHome'.tr;
  static String get navTemplates => 'navTemplates'.tr;
  static String get navReminders => 'navReminders'.tr;
  static String get navSettings => 'navSettings'.tr;

  // ── Templates Screen ──────────────────────────────────────
  static String get exploreTemplates => 'exploreTemplates'.tr;
  static String get exploreTemplatesSubtitle => 'exploreTemplatesSubtitle'.tr;
  static String get tabPhoto => 'tabPhoto'.tr;
  static String get tabVideo => 'tabVideo'.tr;
  static String get tabCard => 'tabCard'.tr;

  // ── Tips, Upload & Image Source Sheets ────────────────────
  static String get tipsTitle => 'tipsTitle'.tr;
  static String get tipsSubtitle => 'tipsSubtitle'.tr;
  static String get recommended => 'recommended'.tr;
  static String get frontFacing => 'frontFacing'.tr;
  static String get goodLighting => 'goodLighting'.tr;
  static String get sharpFocus => 'sharpFocus'.tr;
  static String get avoidThesePhotos => 'avoidThesePhotos'.tr;
  static String get blurredFace => 'blurredFace'.tr;
  static String get faceCovered => 'faceCovered'.tr;
  static String get multiplePeople => 'multiplePeople'.tr;
  static String get choosePhoto => 'choosePhoto'.tr;
  static String get pleaseSelectPhoto => 'pleaseSelectPhoto'.tr;
  static String get pleaseSelectPhotoSubtitle => 'pleaseSelectPhotoSubtitle'.tr;
  static String get addImage => 'addImage'.tr;
  static String get babyMaleFemale => 'babyMaleFemale'.tr;
  static String get supportedFormats => 'supportedFormats'.tr;
  static String get upgradeToPro => 'upgradeToPro'.tr;
  static String get master4kRendering => 'master4kRendering'.tr;
  static String get claim => 'claim'.tr;
  static String get createNow => 'createNow'.tr;
  static String get camera => 'camera'.tr;
  static String get takeAPhoto => 'takeAPhoto'.tr;
  static String get gallery => 'gallery'.tr;
  static String get chooseExisting => 'chooseExisting'.tr;
  static String get generate => 'generate'.tr;
  static String get creatingPhoto => 'creatingPhoto'.tr;
  static String get creatingPhotoSub => 'creatingPhotoSub'.tr;
  static String get creatingVideo => 'creatingVideo'.tr;
  static String get creatingVideoSub => 'creatingVideoSub'.tr;
  static String get creatingCard => 'creatingCard'.tr;
  static String get creatingCardSub => 'creatingCardSub'.tr;
  static String get creatingBirthdayMagic => 'creatingBirthdayMagic'.tr;
  static String get creatingBirthdayMagicSub => 'creatingBirthdayMagicSub'.tr;
  static String get creatingAnniversaryMagic => 'creatingAnniversaryMagic'.tr;
  static String get creatingAnniversaryMagicSub =>
      'creatingAnniversaryMagicSub'.tr;

  // ── Birthday Caption ──────────────────────────────────────
  static String get birthdayCaptionTitle => 'birthdayCaptionTitle'.tr;
  static String get savedCaption => 'savedCaption'.tr;
  static String get enterNameToPersonalize => 'enterNameToPersonalize'.tr;
  static String get enterName => 'enterName'.tr;
  static String get generateCaption => 'generateCaption'.tr;
  static String get forMoreUniqueCaption => 'forMoreUniqueCaption'.tr;
  static String get noSavedCaptions => 'noSavedCaptions'.tr;

  // ── Watermark ─────────────────────────────────────────────
  static String get removeWatermark => 'removeWatermark'.tr;
  static String get removeWatermarkDesc => 'removeWatermarkDesc'.tr;

  // ── Age Calculator & Result ───────────────────────────────
  static String get ageCalculator => 'ageCalculator'.tr;
  static String get currentDate => 'currentDate'.tr;
  static String get dateOfBirth => 'dateOfBirth'.tr;
  static String get change => 'change'.tr;
  static String get calculateAge => 'calculateAge'.tr;
  static String get selectDate => 'selectDate'.tr;
  static String get result => 'result'.tr;
  static String get yourAgeIs => 'yourAgeIs'.tr;
  static String get nextBirthday => 'nextBirthday'.tr;
  static String get youAlreadyLived => 'youAlreadyLived'.tr;

  // ── Card & Generation ─────────────────────────────────────
  static String get addDetails => 'addDetails'.tr;
  static String get addPhoto => 'addPhoto'.tr;
  static String get usedForCelebrationCards => 'usedForCelebrationCards'.tr;
  static String get fullName => 'fullName'.tr;
  static String get celebrationDate => 'celebrationDate'.tr;
  static String get venue => 'venue'.tr;
  static String get generateCard => 'generateCard'.tr;
  static String get creatingYourBirthdayCard => 'creatingYourBirthdayCard'.tr;
  static String get yourPhotoIsReady => 'yourPhotoIsReady'.tr;
  static String get yourVideoIsReady => 'yourVideoIsReady'.tr;
  static String get yourCardIsReady => 'yourCardIsReady'.tr;
  static String get yourAnniversaryCreationIsReady =>
      'yourAnniversaryCreationIsReady'.tr;
  static String get yourBirthdayCardIsReady => 'yourBirthdayCardIsReady'.tr;
  static String get yourBirthdayCreationIsReady =>
      'yourBirthdayCreationIsReady'.tr;
  static String get doYouWantToChangeAnything => 'doYouWantToChangeAnything'.tr;
  static String get saveCard => 'saveCard'.tr;
  static String get savePhoto => 'savePhoto'.tr;
  static String get saveVideo => 'saveVideo'.tr;
  static String get saving => 'saving'.tr;
  static String get generating => 'generating'.tr;
  static String get regenerate => 'regenerate'.tr;
  static String get share => 'share'.tr;
  static String get download => 'download'.tr;
  static String appNotInstalled(String app) =>
      'appNotInstalled'.trFill({'app': app});
  static String get moreImages => 'moreImages'.tr;
  static String get moreVideos => 'moreVideos'.tr;
  static String get moreCards => 'moreCards'.tr;
  static String get goToCollection => 'goToCollection'.tr;
  static String get generateMore => 'generateMore'.tr;
  static String get leaveWithoutSaving => 'leaveWithoutSaving'.tr;
  static String get leaveWithoutSavingDesc => 'leaveWithoutSavingDesc'.tr;
  static String get saveAndContinue => 'saveAndContinue'.tr;

  // ── Creation & Anniversary ────────────────────────────────
  static String get creation => 'creation'.tr;
  static String get deleteCreation => 'deleteCreation'.tr;
  static String get anniversary => 'anniversary'.tr;
  static String get noTemplatesAvailable => 'noTemplatesAvailable'.tr;

  // ── Uninstall Flow ────────────────────────────────────────
  static String get waitBeforeYouGo => 'waitBeforeYouGo'.tr;
  static String get weHateToSeeYouLeave => 'weHateToSeeYouLeave'.tr;
  static String get stayAndKeepCreating => 'stayAndKeepCreating'.tr;
  static String get continueToUninstall => 'continueToUninstall'.tr;
  static String get thankYouForTrying => 'thankYouForTrying'.tr;

  /// "Thank you for using {appName}!" — the app name is never translated.
  static String get uninstallThankYouTitle =>
      'uninstallThankYouTitle'.trFill({'appName': appName});
  static String get appreciateFeedback => 'appreciateFeedback'.tr;

  // ── Settings Screen ───────────────────────────────────────
  static String get settings => 'settings'.tr;
  static const String birthdayPhotoVideoMakerPro = '$appName PRO';
  static String get proBannerSubtitle => 'proBannerSubtitle'.tr;
  static String get upgradePlan => 'upgradePlan'.tr;
  static String get myContentAndData => 'myContentAndData'.tr;
  static String get creationSubtitle => 'creationSubtitle'.tr;
  static String get birthdayReminder => 'birthdayReminder'.tr;
  static String get birthdayReminderSubtitle => 'birthdayReminderSubtitle'.tr;
  static String get preferencesSection => 'preferencesSection'.tr;
  static String get languageSubtitleSettings => 'languageSubtitleSettings'.tr;
  static String get englishUs => 'englishUs'.tr;
  static String get notificationPreferences => 'notificationPreferences'.tr;
  static String get birthdayRemindersAlerts => 'birthdayRemindersAlerts'.tr;
  static String get supportAndFeedbackSection => 'supportAndFeedbackSection'.tr;
  static String get sendFeedback => 'sendFeedback'.tr;
  static String get sendFeedbackSubtitle => 'sendFeedbackSubtitle'.tr;
  static String get rateApp => 'rateApp'.tr;
  static String get submitFeedback => 'submitFeedback'.tr;
  static String get optional => 'optional'.tr;
  static String get feedbackSpacesWarning => 'feedbackSpacesWarning'.tr;
  // Store name follows the platform: App Store on iOS, Play Store on Android.
  static String get rateAppSubtitle =>
      GetPlatform.isIOS ? 'rateAppSubtitle'.tr : 'rateAppSubtitlePlayStore'.tr;
  static String get premiumAndCredits => 'premiumAndCredits'.tr;
  static String get restorePurchases => 'restorePurchases'.tr;
  static String get restorePurchasesSubtitle => GetPlatform.isIOS
      ? 'restorePurchasesSubtitle'.tr
      : 'restorePurchasesSubtitlePlayStore'.tr;
  static String get testLogin => 'testLogin'.tr;
  static String get testLoginSubtitle => 'testLoginSubtitle'.tr;
  static String get legalContent => 'legalContent'.tr;
  static String get enterReviewerCredentials => 'enterReviewerCredentials'.tr;
  static String get reviewerEmailHint => 'reviewerEmailHint'.tr;
  static String get enterPasswordHint => 'enterPasswordHint'.tr;
  static String get pleaseEnterPassword => 'pleaseEnterPassword'.tr;
  static String get pleaseEnterEmail => 'pleaseEnterEmail'.tr;
  static String get pleaseEnterValidEmail => 'pleaseEnterValidEmail'.tr;
  static String get testLoginSuccessful => 'testLoginSuccessful'.tr;
  static String get testLoginSuccessMsg => 'testLoginSuccessMsg'.tr;
  static String get invalidCredentials => 'invalidCredentials'.tr;
  static String get login => 'login'.tr;
  static String get email => 'email'.tr;
  static String get password => 'password'.tr;
  static String versionLabel(String version) =>
      'versionLabel'.trFill({'version': version});

  // ── Reminders ─────────────────────────────────────────────
  static String get remindersTitle => 'remindersTitle'.tr;
  static String get remindersSubtitle => 'remindersSubtitle'.tr;
  static String get thisWeek => 'thisWeek'.tr;
  static String get thisMonth => 'thisMonth'.tr;
  static String get laterSection => 'laterSection'.tr;
  static String get noRemindersYet => 'noRemindersYet'.tr;
  static String get createReminder => 'createReminder'.tr;
  static String upcomingCount(int count) =>
      'upcomingCount'.trFill({'count': '$count'});
  static String get addReminder => 'addReminder'.tr;
  static String get editReminder => 'editReminder'.tr;
  static String get optionalSuffix => 'optionalSuffix'.tr;
  static String get nameHintSophia => 'nameHintSophia'.tr;
  static String get occasion => 'occasion'.tr;
  static String get relationship => 'relationship'.tr;
  static String get birthdayDate => 'birthdayDate'.tr;
  static String get changeArrow => 'changeArrow'.tr;
  static String get includeBirthYear => 'includeBirthYear'.tr;
  static String turningAgeThisYear(int age) =>
      'turningAgeThisYear'.trFill({'age': '$age'});
  static String get editYear => 'editYear'.tr;
  static String get repeatAnnually => 'repeatAnnually'.tr;
  static String repeatAnnuallyOn(String date) =>
      'repeatAnnuallyOn'.trFill({'date': date});
  static String repeatAnnuallyOff(String date) =>
      'repeatAnnuallyOff'.trFill({'date': date});
  static String get notificationTiming => 'notificationTiming'.tr;
  static String get multiSelect => 'multiSelect'.tr;
  static String get onTheDay => 'onTheDay'.tr;
  static String get oneDayBefore => 'oneDayBefore'.tr;
  static String get oneDayBeforeSub => 'oneDayBeforeSub'.tr;
  static String get threeDaysBefore => 'threeDaysBefore'.tr;
  static String get threeDaysBeforeSub => 'threeDaysBeforeSub'.tr;
  static String get oneWeekBefore => 'oneWeekBefore'.tr;
  static String get oneWeekBeforeSub => 'oneWeekBeforeSub'.tr;
  static String get reminderTime => 'reminderTime'.tr;
  static String get saveReminder => 'saveReminder'.tr;
  static String get selectYear => 'selectYear'.tr;
  static String get deleteReminder => 'deleteReminder'.tr;
  static String get deleteReminderConfirmPrefix =>
      'deleteReminderConfirmPrefix'.tr;
  static String get detailsSection => 'detailsSection'.tr;
  static String get notificationTimingSection => 'notificationTimingSection'.tr;
  static String get todayExclaim => 'todayExclaim'.tr;
  static String daysToGo(int days) => 'daysToGo'.trFill({'days': '$days'});
  static String detailsTitle(String name) =>
      'detailsTitle'.trFill({'name': name});
  static String get enableRepeatOrFutureDate => 'enableRepeatOrFutureDate'.tr;
  static String get pleaseEnterVenue => 'pleaseEnterVenue'.tr;
  static String get pleaseEnterFullName => 'pleaseEnterFullName'.tr;
  static String get selectAtLeastOneTiming => 'selectAtLeastOneTiming'.tr;
  static String get reminderTimePassed => 'reminderTimePassed'.tr;
  static String get reminderUpdatedSuccess => 'reminderUpdatedSuccess'.tr;
  static String get reminderSavedSuccess => 'reminderSavedSuccess'.tr;
  static String get failedToSaveReminder => 'failedToSaveReminder'.tr;
  static String get periodAm => 'periodAm'.tr;
  static String get periodPm => 'periodPm'.tr;
  static String timePrompt(String time) => 'timePrompt'.trFill({'time': time});

  // ── Creation extras ───────────────────────────────────────
  static String get noCreationYet => 'noCreationYet'.tr;
  static String get deleteSelected => 'deleteSelected'.tr;
  static String deleteSelectedDesc(int count) =>
      'deleteSelectedDesc'.trFill({'count': '$count'});
  static String get yesDelete => 'yesDelete'.tr;
  static String get deletePhoto => 'deletePhoto'.tr;
  static String get removeThisImageConfirm => 'removeThisImageConfirm'.tr;
  static String get deleteVideo => 'deleteVideo'.tr;
  static String get deleteCard => 'deleteCard'.tr;
  static String get removeThisVideoConfirm => 'removeThisVideoConfirm'.tr;
  static String get removeThisCardConfirm => 'removeThisCardConfirm'.tr;
  static String get deleteCreationPermanentDesc =>
      'deleteCreationPermanentDesc'.tr;
  static String get deletedSuccessfully => 'deletedSuccessfully'.tr;
  static String get failedToShare => 'failedToShare'.tr;
  static String get restorePurchaseSuccess => 'restorePurchaseSuccess'.tr;
  static String get noPurchasesToRestore => 'noPurchasesToRestore'.tr;
  static String get restorePurchaseFailed => 'restorePurchaseFailed'.tr;
  static String get fileNotFound => 'fileNotFound'.tr;
  static const String watermarkLabel = appName;
  static String get sectionToday => 'sectionToday'.tr;
  static String get pleaseAddAPhoto => 'pleaseAddAPhoto'.tr;
  static String get pleaseAddBothPhotos => 'pleaseAddBothPhotos'.tr;
  static String get noFaceDetectedUpload => 'noFaceDetectedUpload'.tr;
  static String get multipleFacesDetectedUpload =>
      'multipleFacesDetectedUpload'.tr;

  // ── Caption extras ────────────────────────────────────────
  static String forCategory(String category) =>
      'forCategory'.trFill({'category': category});
  static String get nameHintAlice => 'nameHintAlice'.tr;
  static String get pleaseEnterAName => 'pleaseEnterAName'.tr;

  // ── Age calculator extras ─────────────────────────────────
  static String get years => 'years'.tr;
  static String get months => 'months'.tr;
  static String get days => 'days'.tr;
  static String get birthdayLabel => 'birthdayLabel'.tr;
  static String get dayOfTheWeek => 'dayOfTheWeek'.tr;
  static String get inYears => 'inYears'.tr;
  static String get inMonths => 'inMonths'.tr;
  static String get inWeeks => 'inWeeks'.tr;
  static String get inDays => 'inDays'.tr;
  static String get inHours => 'inHours'.tr;
  static String get inMinutes => 'inMinutes'.tr;
  static String get inSeconds => 'inSeconds'.tr;
  static String get dateOfBirthTitleCase => 'dateOfBirthTitleCase'.tr;
  static String get weekdayMonday => 'weekdayMonday'.tr;
  static String get weekdayTuesday => 'weekdayTuesday'.tr;
  static String get weekdayWednesday => 'weekdayWednesday'.tr;
  static String get weekdayThursday => 'weekdayThursday'.tr;
  static String get weekdayFriday => 'weekdayFriday'.tr;
  static String get weekdaySaturday => 'weekdaySaturday'.tr;
  static String get weekdaySunday => 'weekdaySunday'.tr;

  // ── Common sheets / unlock / badges ───────────────────────
  static String get insufficientCredits => 'insufficientCredits'.tr;
  static String get insufficientCreditsSubtitle =>
      'insufficientCreditsSubtitle'.tr;
  static String get getMoreCredits => 'getMoreCredits'.tr;
  static String get allowPhotoAccess => 'allowPhotoAccess'.tr;
  static String get allowPhotoAccessSubtitle => 'allowPhotoAccessSubtitle'.tr;
  static String get allowAccess => 'allowAccess'.tr;
  static String get notNow => 'notNow'.tr;
  static String get stayUpdated => 'stayUpdated'.tr;
  static String get stayUpdatedSubtitle => 'stayUpdatedSubtitle'.tr;
  static String get remindersOnTime => 'remindersOnTime'.tr;
  static String get remindersOnTimeSubtitle => 'remindersOnTimeSubtitle'.tr;
  static String get allowNotification => 'allowNotification'.tr;
  static String get upgradeToPremium => 'upgradeToPremium'.tr;
  static String get removeWatermarkAd => 'removeWatermarkAd'.tr;
  static String get deleteItemBadge => 'deleteItemBadge'.tr;
  static String get areYouSureBadge => 'areYouSureBadge'.tr;
  static String get exitAppBadge => 'exitAppBadge'.tr;
  static String get allDoneBadge => 'allDoneBadge'.tr;

  // ── Force update ──────────────────────────────────────────
  static String get timeForNewUpdate => 'timeForNewUpdate'.tr;
  static String get forceUpdateDefaultMessage => 'forceUpdateDefaultMessage'.tr;
  static String get updateRequiredBadge => 'updateRequiredBadge'.tr;
  static String get updateAvailableBadge => 'updateAvailableBadge'.tr;
  static String get updateLater => 'updateLater'.tr;
  static String get openingStore => 'openingStore'.tr;
  static String get updateNow => 'updateNow'.tr;
  static String get newBadge => 'newBadge'.tr;

  // ── Exit / save dialogs ───────────────────────────────────
  static String get leavingSoSoon => 'leavingSoSoon'.tr;
  static String get leavingSoSoonDesc => 'leavingSoSoonDesc'.tr;

  // ── Common dialogs ──
  static String get dlgExitTitle => 'dlgExitTitle'.tr;
  static String get dlgExitDesc => 'dlgExitDesc'.tr;
  static String get dlgExitBtn => 'dlgExitBtn'.tr;
  static String get dlgLeaveTitle => 'dlgLeaveTitle'.tr;
  static String get dlgLeaveDesc => 'dlgLeaveDesc'.tr;
  static String get dlgKeepEditing => 'dlgKeepEditing'.tr;
  static String get dlgLeaveBtn => 'dlgLeaveBtn'.tr;
  static String get dlgSaveBeforeTitle => 'dlgSaveBeforeTitle'.tr;
  static String get dlgSaveBeforeDesc => 'dlgSaveBeforeDesc'.tr;
  static String get dlgSaveAndContinue => 'dlgSaveAndContinue'.tr;
  static String get dlgGoAnyway => 'dlgGoAnyway'.tr;
  static String get dlgNsfwTitle => 'dlgNsfwTitle'.tr;
  static String get dlgNsfwDesc => 'dlgNsfwDesc'.tr;
  static String get dlgNsfwBtn => 'dlgNsfwBtn'.tr;

  // ── Transactions ──────────────────────────────────────────
  static String get transactions => 'transactions'.tr;
  static String get transactionsSubtitle => 'transactionsSubtitle'.tr;
  static String get availableCredits => 'availableCredits'.tr;
  static String get txnAll => 'txnAll'.tr;
  static String get txnCredited => 'txnCredited'.tr;
  static String get txnDebited => 'txnDebited'.tr;
  static String get txnEmptyTitle => 'txnEmptyTitle'.tr;
  static String get txnEmptyDesc => 'txnEmptyDesc'.tr;
  static String txnBalance(String count) =>
      'txnBalance'.trFill({'count': count});
  static String get today => 'today'.tr;
  static String get yesterday => 'yesterday'.tr;
  static String get dlgDeleteDesc => 'dlgDeleteDesc'.tr;
  static String get yesExit => 'yesExit'.tr;
  static String get stayHere => 'stayHere'.tr;
  static String get discard => 'discard'.tr;
  static String get photoSavedToGallery => 'photoSavedToGallery'.tr;
  static String get videoSavedToGallery => 'videoSavedToGallery'.tr;
  static String get cardSavedToGallery => 'cardSavedToGallery'.tr;
  static String get photoSavedTitle => 'photoSavedTitle'.tr;
  static String get videoSavedTitle => 'videoSavedTitle'.tr;
  static String get cardSavedTitle => 'cardSavedTitle'.tr;
  static String get hdPhotoSavedMessage => 'hdPhotoSavedMessage'.tr;
  static String get hdVideoSavedMessage => 'hdVideoSavedMessage'.tr;
  static String get hdCardSavedMessage => 'hdCardSavedMessage'.tr;
  static String get failedToSavePhoto => 'failedToSavePhoto'.tr;
  static String get failedToSaveVideo => 'failedToSaveVideo'.tr;
  static String get failedToSaveCard => 'failedToSaveCard'.tr;
}
