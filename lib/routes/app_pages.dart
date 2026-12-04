import 'package:get/get.dart';

import 'app_routes.dart';
import '../ui/age_calculator/age_calculator_screen.dart';
import '../ui/age_calculator/age_result_screen.dart';
import '../ui/card/add_card_details_screen.dart';
import '../ui/card/card_full_preview_screen.dart';
import '../ui/card/card_generating_screen.dart';
import '../ui/card/card_result_screen.dart';
import '../ui/creation/creation_preview_screen.dart';
import '../ui/creation/creation_screen.dart';
import '../ui/settings/transactions_screen.dart';
import '../ui/home/home_screen.dart';
import '../ui/language/language_screen.dart';
import '../ui/no_internet/no_internet_screen.dart';
import '../ui/onboarding/onboarding_screen.dart';
import '../ui/paywall/paywall_screen.dart';
import '../ui/reminders/add_reminder_screen.dart';
import '../ui/reminders/reminder_detail_screen.dart';
import '../ui/result/report_problem_screen.dart';
import '../ui/settings/feedback_screen.dart';
import '../ui/splash/splash_screen.dart';
import '../ui/uninstall/uninstall_reason_screen.dart';
import '../ui/uninstall/uninstall_retention_screen.dart';
import '../ui/uninstall/uninstall_thank_you_screen.dart';

class AppPages {
  AppPages._();

  static const initial = AppRoutes.splash;

  static final pages = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.language,
      page: () => const LanguageScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.onboarding,
      page: () => const OnboardingScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.paywall,
      page: () => const PaywallScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.addReminder,
      page: () => const AddReminderScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.reminderDetail,
      page: () => const ReminderDetailScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.ageCalculator,
      page: () => const AgeCalculatorScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.ageResult,
      page: () => const AgeResultScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.feedback,
      page: () => const FeedbackScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.creation,
      page: () => const CreationScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.transactions,
      page: () => const TransactionsScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.creationPreview,
      page: () => const CreationPreviewScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.addCardDetails,
      page: () => const AddCardDetailsScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.cardGenerating,
      page: () => const CardGeneratingScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.cardResult,
      page: () => const CardResultScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.cardFullPreview,
      page: () => const CardFullPreviewScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.uninstallRetention,
      page: () => const UninstallRetentionScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.uninstallReason,
      page: () => const UninstallReasonScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.uninstallThankYou,
      page: () => const UninstallThankYouScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.reportProblem,
      page: () => const ReportProblemScreen(),
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.noInternet,
      page: () => const NoInternetScreen(),
      transition: Transition.noTransition,
    ),
  ];
}
