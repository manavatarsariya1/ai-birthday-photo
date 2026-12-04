import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'routes/app_routes.dart';
import 'services/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'constant/app_constant.dart';
import 'firebase_options.dart';
import 'localization/app_translations.dart';
import 'routes/app_pages.dart';
import 'services/generation_job_poll_service.dart';
import 'services/log_event_manager.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'utils/app_route_observer.dart';
import 'utils/pref_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Silence logs in release mode; in debug mode only allow API & Ads logs
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  } else {
    final defaultDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message == null) return;
      final isAllowed = message.contains('[AD]') ||
          message.contains('[ADService]') ||
          message.contains('[PaywallFlow]') ||
          message.contains('[OfferDialog]') ||
          message.contains('[DynamicAdWidget]') ||
          message.contains('[AD LOADED]') ||
          message.contains('[RevenueThresholdManager]') ||
          message.contains('[API') ||
          message.startsWith('┌──') ||
          message.startsWith('│') ||
          message.startsWith('└──');
      if (isAllowed) {
        defaultDebugPrint(message, wrapWidth: wrapWidth);
      }
    };
  }

  // 1. Lock app orientation to Portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Status bar styling
  SystemChrome.setSystemUIOverlayStyle(_whiteStatusBarStyle);

  // 2. Initialize Firebase & SharedPreferences
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
    );
    FlutterError.onError = (FlutterErrorDetails details) {
      // Layout overflows (e.g. RenderFlex +2px) are UI warnings, not real
      // crashes — reporting them as fatal floods Crashlytics.
      final message = details.exceptionAsString();
      final isLayoutOverflow = message.contains('A RenderFlex overflowed') ||
          message.contains('A RenderFlex overflowed by') ||
          message.contains('overflowed by');
      if (isLayoutOverflow) {
        FirebaseCrashlytics.instance.recordFlutterError(details);
        return;
      }
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      final message = error.toString();
      final isLayoutOverflow = message.contains('A RenderFlex overflowed') ||
          message.contains('overflowed by');
      FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        fatal: !isLayoutOverflow,
      );
      return true;
    };
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
    await FirebasePerformance.instance.setPerformanceCollectionEnabled(true);
  } catch (e) {
    if (kDebugMode) {
      debugPrint('Firebase init error: $e');
    }
  }
  await PrefService.init();
  await NotificationService().initialize();
  await GenerationJobPollService.init();

  Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
    final hasInternet =
        results.isNotEmpty && !results.every((r) => r == ConnectivityResult.none);
    if (!hasInternet) {
      if (Get.currentRoute != AppRoutes.noInternet) {
        Get.toNamed(AppRoutes.noInternet);
      }
    } else {
      if (Get.currentRoute == AppRoutes.noInternet) {
        Get.back();
      }
    }
  });

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return WithForegroundTask(
          child: _GenerationPollBootstrap(
            child: GetMaterialApp(
              title: appName,
              debugShowCheckedModeBanner: false,
              scrollBehavior: const MaterialScrollBehavior().copyWith(
                overscroll: false,
              ),
              theme: AppTheme.lightTheme,
              themeMode: ThemeMode.light,
              defaultTransition: appDefaultTransition,
              transitionDuration: Duration.zero,
              translations: AppTranslations(),
              locale: const Locale('en', 'US'),
              fallbackLocale: const Locale('en', 'US'),
              initialRoute: AppPages.initial,
              getPages: AppPages.pages,
              navigatorObservers: [
                AppRouteObserver.instance,
                if (LogEventManager.observer != null) LogEventManager.observer!,
              ],
              // App-wide safe area: notch / status bar / home indicator /
              // display cutouts. Nested SafeAreas become no-ops for edges
              // already consumed (no double padding).
              // White status bar background with dark (black) icons/text.
              builder: (context, child) {
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: _whiteStatusBarStyle,
                  child: ColoredBox(
                    color: AppColors.whiteColor,
                    child: SafeArea(
                      maintainBottomViewPadding: true,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// App-wide system bars: white background, dark (black) icons and text.
const SystemUiOverlayStyle _whiteStatusBarStyle = SystemUiOverlayStyle(
  statusBarColor: AppColors.whiteColor,
  statusBarIconBrightness: Brightness.dark, // Android: black icons
  statusBarBrightness: Brightness.light, // iOS: black text
  systemNavigationBarColor: AppColors.whiteColor,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Resumes a pending generation poll after cold start / force-stop recovery.
class _GenerationPollBootstrap extends StatefulWidget {
  const _GenerationPollBootstrap({required this.child});

  final Widget child;

  @override
  State<_GenerationPollBootstrap> createState() =>
      _GenerationPollBootstrapState();
}

class _GenerationPollBootstrapState extends State<_GenerationPollBootstrap> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GenerationJobPollService.resumePendingIfNeeded();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
