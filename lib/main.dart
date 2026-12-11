import 'dart:async';
import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_performance/firebase_performance.dart';
import 'services/notification_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:no_screenshot/no_screenshot.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'constant/app_constant.dart';
import 'firebase_options.dart';
import 'localization/app_translations.dart';
import 'routes/app_pages.dart';
import 'services/analytics/screen_analytics_mixin.dart';
import 'services/connectivity_service.dart';
import 'services/device_info_service.dart';
import 'services/generation_job_poll_service.dart';
import 'services/generation_inbox.dart';
import 'services/log_event_manager.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'utils/app_route_observer.dart';
import 'utils/pref_service.dart';
import 'utils/status_bar_color.dart';
import 'services/meta_sdk_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Silence logs in release mode; in debug mode only allow API & Ads logs
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  } else {
    final defaultDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message == null) return;
      final isAllowed =
          message.contains('[AD]') ||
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

  // 1. Lock app orientation to Portrait (also set in AndroidManifest /
  //    Info.plist so it never rotates, even before Flutter starts).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Screenshots / screen recording: blocked in release only when
  // [blockScreenshotsInRelease] is true. Debug builds always allow them.
  // Keep in step with BLOCK_SCREENSHOTS in MainActivity.kt.
  try {
    if (!kDebugMode && blockScreenshotsInRelease) {
      await NoScreenshot.instance.screenshotOff();
    } else {
      await NoScreenshot.instance.screenshotOn();
    }
  } catch (_) {}

  // Status bar styling
  SystemChrome.setSystemUIOverlayStyle(whiteStatusBarStyle);

  // 2. Initialize Firebase & SharedPreferences
  try {
    await Firebase.initializeApp(
      // Android: no options → Firebase reads the google-services.json of
      // the build type (debug = current dev project, release = live
      // project birthday-photo---2026). iOS still uses firebase_options.
      options: Platform.isAndroid
          ? null
          : DefaultFirebaseOptions.currentPlatform,
    );
    // App Check:
    //  • Play Store builds → Play Integrity (Android) / App Attest (iOS).
    //  • debug builds → debug provider (token printed in logcat, add it in
    //    Firebase console → App Check → Manage debug tokens).
    //  • A release APK installed outside Play (adb / file) can never pass
    //    Play Integrity. To test one, build it with a registered debug token:
    //      flutter build apk --release --dart-define=APP_CHECK_DEBUG_TOKEN=<token>
    //    Never upload a build made with that flag to the Play Store.
    const appCheckDebugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');
    const useAppCheckDebug = kDebugMode || appCheckDebugToken != '';
    await FirebaseAppCheck.instance.activate(
      providerAndroid: useAppCheckDebug
          ? AndroidDebugProvider(
              debugToken: appCheckDebugToken.isEmpty
                  ? null
                  : appCheckDebugToken,
            )
          : const AndroidPlayIntegrityProvider(),
      providerApple: useAppCheckDebug
          ? AppleDebugProvider(
              debugToken: appCheckDebugToken.isEmpty
                  ? null
                  : appCheckDebugToken,
            )
          : const AppleAppAttestProvider(),
    );
    FlutterError.onError = (FlutterErrorDetails details) {
      // Layout overflows (e.g. RenderFlex +2px) are UI warnings, not real
      // crashes — reporting them as fatal floods Crashlytics.
      final message = details.exceptionAsString();
      final isLayoutOverflow =
          message.contains('A RenderFlex overflowed') ||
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
      final isLayoutOverflow =
          message.contains('A RenderFlex overflowed') ||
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
  // Real version from pubspec, before any API call uses it.
  await loadAppVersion();
  // Last backend URL from Remote Config (server_url_config), if any.
  loadSavedServerUrls();
  await NotificationService().initialize();
  await GenerationJobPollService.init();
  // Saves results that finished in the background, "New" badges.
  GenerationInbox.init();

  // device_info: only on the very first open of this install (flag in prefs).
  unawaited(DeviceInfoService.logDeviceInfoOnce());

  // No internet → the No Internet screen blocks the app until it is back.
  unawaited(ConnectivityService.init());

  // Meta (Facebook) SDK — app open / install events for Meta Ads.
  await MetaSdkService.init();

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
              // Language the user picked earlier, so the app opens in it
              // after a restart (not back in English).
              locale: _savedLocale(),
              fallbackLocale: const Locale('en', 'US'),
              initialRoute: AppPages.initial,
              getPages: AppPages.pages,
              // Keeps the No Internet screen on top if something navigates
              // (e.g. offAllNamed) while offline.
              routingCallback: (_) => ConnectivityService.onRouteChanged(),
              navigatorObservers: [
                AppRouteObserver.instance,
                AppRouteObserver.pages,
                // Logs `{screen}_view` again when the user comes back to a
                // screen (ScreenAnalyticsMixin).
                analyticsRouteObserver,
                if (LogEventManager.observer != null) LogEventManager.observer!,
              ],
              // App-wide safe area: notch / status bar / home indicator /
              // display cutouts. Nested SafeAreas become no-ops for edges
              // already consumed (no double padding).
              // White status bar background with black icons/text, app-wide.
              builder: (context, child) {
                // The status bar strip is white app-wide; a screen can tint
                // it with StatusBarColor (e.g. pink on Onboarding).
                return ValueListenableBuilder<Color>(
                  valueListenable: statusBarBgColor,
                  child: SafeArea(
                    // No maintainBottomViewPadding: while the keyboard is
                    // open it already covers the nav bar, so keeping that
                    // padding left an empty band above the keyboard (bottom
                    // sheets and screens with text fields).
                    child: child ?? const SizedBox.shrink(),
                  ),
                  builder: (context, topColor, safeChild) {
                    return AnnotatedRegion<SystemUiOverlayStyle>(
                      value: whiteStatusBarStyle.copyWith(
                        statusBarColor: topColor,
                      ),
                      child: ColoredBox(
                        color: AppColors.whiteColor,
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              height: MediaQuery.paddingOf(context).top,
                              child: ColoredBox(color: topColor),
                            ),
                            Positioned.fill(child: safeChild!),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// The language saved on the Language screen, or English if none (or if
/// it is no longer supported).
Locale _savedLocale() {
  final code = PrefService.getString(PrefService.selectedLanguageCode);
  if (code.isNotEmpty && AppTranslations.isSupported(code)) {
    return AppTranslations.localeFor(code);
  }
  return const Locale('en', 'US');
}

/// App-wide system bars: white background, black icons and text.
const SystemUiOverlayStyle whiteStatusBarStyle = SystemUiOverlayStyle(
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
