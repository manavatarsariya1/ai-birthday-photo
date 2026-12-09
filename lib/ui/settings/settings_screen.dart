import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../controllers/creation/creation_controller.dart';
import '../../controllers/home/home_controller.dart';
import '../../controllers/settings/settings_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/api_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../services/remote_config_service.dart';
import '../../utils/success_dialog.dart';
import '../../utils/new_badges.dart';
import '../../services/rate_us_service.dart';
import '../../utils/rate_us_sheet.dart';
import '../../services/ad_service/ad_services.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with ScreenAnalyticsMixin<SettingsScreen> {
  late final controller = Get.put(SettingsController());

  @override
  String get analyticsScreenName => AnalyticsScreen.settings;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 28.h),
        physics: const ClampingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CommonText.text(
              title: AppStrings.settings,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              textColor: AppColors.blackColor,
            ),
            SizedBox(height: 16.h),

            // Hidden for premium users (live RevenueCat status).
            Obx(
              () => ADService.isSubscribed()
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: EdgeInsets.only(bottom: 20.h),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(16.r),
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: CommonText.text(
                                    title:
                                        AppStrings.birthdayPhotoVideoMakerPro,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    textColor: AppColors.whiteColor,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Icon(
                                  Icons.verified_rounded,
                                  size: 16.r,
                                  color: AppColors.whiteColor,
                                ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            CommonText.text(
                              title: AppStrings.proBannerSubtitle,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              textColor: AppColors.whiteColor.withValues(
                                alpha: 0.9,
                              ),
                            ),
                            SizedBox(height: 14.h),
                            GestureDetector(
                              onTap: controller.openPaywall,
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(vertical: 11.h),
                                decoration: BoxDecoration(
                                  color: AppColors.whiteColor,
                                  borderRadius: BorderRadius.circular(9999.r),
                                ),
                                alignment: Alignment.center,
                                child: CommonText.text(
                                  title: AppStrings.upgradePlan,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  textColor: AppColors.blackColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),

            // ── MY CONTENT AND DATA ───────────────────────────────────
            _SectionHeader(AppStrings.myContentAndData),
            SizedBox(height: 8.h),
            _SettingsGroupCard(
              children: [
                _SettingsTile(
                  icon: Icons.photo_library_outlined,
                  title: AppStrings.creation,
                  subtitle: AppStrings.creationSubtitle,
                  // Unopened results saved in Creations.
                  badge: Obx(() {
                    final n = CreationController.unseenCount.value;
                    if (n == 0) return const SizedBox.shrink();
                    return Padding(
                      padding: EdgeInsets.only(right: 4.w),
                      child: CountBadge(count: n),
                    );
                  }),
                  onTap: () {
                    LogEventManager.logClick(
                      AnalyticsScreen.settings,
                      'creations',
                    );
                    Get.toNamed(AppRoutes.creation);
                  },
                ),
                _divider(),
                _SettingsTile(
                  icon: Icons.celebration_outlined,
                  title: AppStrings.birthdayReminder,
                  subtitle: AppStrings.birthdayReminderSubtitle,
                  onTap: controller.openReminders,
                ),
              ],
            ),
            SizedBox(height: 18.h),

            // ── PREFERENCES ───────────────────────────────────────────
            _SectionHeader(AppStrings.preferencesSection),
            SizedBox(height: 8.h),
            _SettingsGroupCard(
              children: [
                _SettingsTile(
                  icon: Icons.translate_rounded,
                  title: AppStrings.language,
                  // Selected language's full name under the title (e.g.
                  // "हिन्दी"), never a short code like "hi".
                  subtitle: controller.currentLanguageDisplayName,
                  onTap: controller.openLanguage,
                ),
                _divider(),
                // Credit history (replaces the old notification toggle).
                _SettingsTile(
                  icon: Icons.receipt_long_rounded,
                  title: AppStrings.transactions,
                  subtitle: AppStrings.transactionsSubtitle,
                  onTap: () {
                    LogEventManager.logEvent('settings_transactions_click');
                    Get.toNamed(AppRoutes.transactions);
                  },
                ),
              ],
            ),
            SizedBox(height: 18.h),

            DynamicAdWidget(adLabel: ADLabelKey.settingsMiddleAd),
            SizedBox(height: 18.h),

            // ── SUPPORT & FEEDBACK ────────────────────────────────────
            _SectionHeader(AppStrings.supportAndFeedbackSection),
            SizedBox(height: 8.h),
            _SettingsGroupCard(
              children: [
                _SettingsTile(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: AppStrings.sendFeedback,
                  subtitle: AppStrings.sendFeedbackSubtitle,
                  onTap: controller.openFeedback,
                ),
                _divider(),
                _SettingsTile(
                  icon: Icons.star_outline_rounded,
                  title: AppStrings.rateApp,
                  subtitle: AppStrings.rateAppSubtitle,
                  onTap: () =>
                      RateUsService.show(source: RateUsSheetSource.settings),
                ),
              ],
            ),
            SizedBox(height: 18.h),

            // ── PREMIUM & CREDITS ─────────────────────────────────────
            _SectionHeader(AppStrings.premiumAndCredits),
            SizedBox(height: 8.h),
            _SettingsGroupCard(
              children: [
                _SettingsTile(
                  icon: Icons.laptop_mac_rounded,
                  title: AppStrings.restorePurchases,
                  subtitle: AppStrings.restorePurchasesSubtitle,
                  onTap: controller.restorePurchases,
                ),
                // Remote Config show_test_login (bool) — hidden unless true.
                if (RemoteConfigService.showTestLogin) ...[
                  _divider(),
                  _SettingsTile(
                    icon: Icons.verified_outlined,
                    title: AppStrings.testLogin,
                    subtitle: AppStrings.testLoginSubtitle,
                    onTap: () => _showTestLoginSheet(context),
                  ),
                ],
              ],
            ),
            SizedBox(height: 18.h),

            // ── LEGAL CONTENT ─────────────────────────────────────────
            _SectionHeader(AppStrings.legalContent),
            SizedBox(height: 8.h),
            _SettingsGroupCard(
              children: [
                _SettingsTile(
                  icon: Icons.verified_user_outlined,
                  title: AppStrings.privacyPolicy,
                  onTap: () {
                    LogEventManager.logClick(
                      AnalyticsScreen.settings,
                      'privacy_policy',
                    );
                    openExternalUrl(privacyPolicyUrl);
                  },
                ),
                _divider(),
                _SettingsTile(
                  icon: Icons.gavel_rounded,
                  title: AppStrings.termsOfUse,
                  onTap: () {
                    LogEventManager.logClick(
                      AnalyticsScreen.settings,
                      'terms_of_use',
                    );
                    openExternalUrl(termsAndConditionsUrl);
                  },
                ),
              ],
            ),
            SizedBox(height: 20.h),

            // ── Version Footer ────────────────────────────────────────
            Center(
              child: Obx(
                () => CommonText.text(
                  // Only the version name, e.g. "Version 1.0.0" (from
                  // pubspec `version: 1.0.0+1`, the part before "+").
                  title: AppStrings.versionLabel(controller.appVersion.value),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.45),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() =>
      Divider(height: 1, color: AppColors.blackColor.withValues(alpha: 0.06));

  static const String _testLoginSheet = 'test_login_sheet';

  void _showTestLoginSheet(BuildContext context) {
    LogEventManager.logEvent('settings_test_login_click');
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final emailFocus = FocusNode();
    final passwordFocus = FocusNode();
    String? emailError;
    String? passwordError;
    bool isLoading = false;
    bool obscurePassword = true;

    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setModalState) => SafeArea(
          child: Container(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
            decoration: BoxDecoration(
              color: AppColors.whiteColor,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: AppColors.blackColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: CommonText.text(
                          title: AppStrings.testLogin,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(_testLoginSheet, 'close');
                          Get.back();
                        },
                        child: Container(
                          width: 28.r,
                          height: 28.r,
                          decoration: BoxDecoration(
                            color: AppColors.primaryPink.withValues(
                              alpha: 0.12,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close,
                            size: 16.r,
                            color: AppColors.primaryPink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  CommonText.text(
                    title: AppStrings.enterReviewerCredentials,
                    fontSize: 12,
                    textColor: AppColors.blackColor.withValues(alpha: 0.55),
                  ),
                  SizedBox(height: 16.h),
                  CommonText.text(
                    title: AppStrings.email,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    textColor: AppColors.blackColor,
                  ),
                  SizedBox(height: 6.h),
                  TextField(
                    controller: emailController,
                    focusNode: emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (_) {
                      if (emailError != null) {
                        setModalState(() => emailError = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: AppStrings.reviewerEmailHint,
                      filled: true,
                      fillColor: AppColors.captionCardBg,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (emailError != null) ...[
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 14.r,
                          color: AppColors.errorColor,
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: CommonText.text(
                            title: emailError!,
                            fontSize: 11.5,
                            textColor: AppColors.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 12.h),
                  CommonText.text(
                    title: AppStrings.password,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    textColor: AppColors.blackColor,
                  ),
                  SizedBox(height: 6.h),
                  TextField(
                    controller: passwordController,
                    focusNode: passwordFocus,
                    obscureText: obscurePassword,
                    onChanged: (_) {
                      if (passwordError != null) {
                        setModalState(() => passwordError = null);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: AppStrings.enterPasswordHint,
                      filled: true,
                      fillColor: AppColors.captionCardBg,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18.r,
                          color: AppColors.blackColor.withValues(alpha: 0.5),
                        ),
                        onPressed: () {
                          LogEventManager.logClick(
                            _testLoginSheet,
                            'password_toggle',
                          );
                          setModalState(
                            () => obscurePassword = !obscurePassword,
                          );
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (passwordError != null) ...[
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 14.r,
                          color: AppColors.errorColor,
                        ),
                        SizedBox(width: 4.w),
                        Flexible(
                          child: CommonText.text(
                            title: passwordError!,
                            fontSize: 11.5,
                            textColor: AppColors.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                  SizedBox(height: 18.h),
                  CommonButton.primary(
                    title: AppStrings.login,
                    isLoading: isLoading,
                    onTap: () async {
                      if (isLoading) return;
                      LogEventManager.logClick(_testLoginSheet, 'login');
                      final email = emailController.text.trim();
                      final password = passwordController.text.trim();
                      if (email.isEmpty) {
                        setModalState(
                          () => emailError = AppStrings.pleaseEnterEmail,
                        );
                        emailFocus.requestFocus();
                        return;
                      }
                      if (!GetUtils.isEmail(email)) {
                        setModalState(
                          () => emailError = AppStrings.pleaseEnterValidEmail,
                        );
                        emailFocus.requestFocus();
                        return;
                      }
                      if (password.isEmpty) {
                        setModalState(
                          () => passwordError = AppStrings.pleaseEnterPassword,
                        );
                        passwordFocus.requestFocus();
                        return;
                      }
                      setModalState(() => isLoading = true);
                      try {
                        final response = await ApiService.post(
                          url: '${baseUrl}auth/test-login',
                          body: {'email': email, 'password': password},
                        );
                        if (response != null &&
                            (response.statusCode == 200 ||
                                response.statusCode == 201)) {
                          // Tester-only screen: show the backend message
                          // as-is (no translation).
                          String msg = AppStrings.testLoginSuccessMsg;
                          try {
                            final decoded = jsonDecode(response.body);
                            if (decoded is Map &&
                                decoded['message'] != null &&
                                decoded['message']
                                    .toString()
                                    .trim()
                                    .isNotEmpty) {
                              msg = decoded['message'].toString().trim();
                            }
                          } catch (_) {}
                          if (Get.isRegistered<HomeController>()) {
                            final homeCtrl = Get.find<HomeController>();
                            homeCtrl.fetchCredits();
                            homeCtrl.selectedTabIndex.value = 0;
                          }
                          Get.back();
                          Get.until(
                            (route) =>
                                route.settings.name == AppRoutes.home ||
                                route.isFirst,
                          );
                          // Home is on screen now: popup in its middle.
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            SuccessDialog.show(
                              message: msg,
                              buttonText: 'gotIt'.tr,
                              analyticsKey: 'test_login_success_dialog',
                            );
                          });
                        } else {
                          AppToast.showError(AppStrings.invalidCredentials);
                        }
                      } finally {
                        if (context.mounted) {
                          setModalState(() => isLoading = false);
                        }
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return CommonText.text(
      title: title,
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      textColor: AppColors.blackColor.withValues(alpha: 0.7),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroupCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.reminderCardBg,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: AppColors.borderColor.withValues(alpha: 0.7),
          width: 1.w,
        ),
      ),
      child: Column(children: children),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;

  const _IconBadge({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36.r,
      height: 36.r,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18.r, color: AppColors.primaryPink),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  /// Small widget before the arrow (e.g. a count badge).
  final Widget? badge;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Row(
          children: [
            _IconBadge(icon: icon),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CommonText.text(
                    title: title,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    textColor: AppColors.blackColor,
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 10.h),
                    CommonText.text(
                      title: subtitle!,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      textColor: AppColors.blackColor.withValues(alpha: 0.55),
                    ),
                  ],
                ],
              ),
            ),
            ?badge,
            Icon(
              Icons.chevron_right_rounded,
              size: 20.r,
              color: AppColors.blackColor.withValues(alpha: 0.45),
            ),
          ],
        ),
      ),
    );
  }
}
