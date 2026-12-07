import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../controllers/home/home_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/force_update_dialog.dart';

class UninstallRetentionScreen extends StatefulWidget {
  const UninstallRetentionScreen({super.key});

  @override
  State<UninstallRetentionScreen> createState() =>
      _UninstallRetentionScreenState();
}

class _UninstallRetentionScreenState extends State<UninstallRetentionScreen>
    with ScreenAnalyticsMixin<UninstallRetentionScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.uninstallRetention;

  bool _updateGateStarted = false;

  @override
  void initState() {
    super.initState();
    // Uninstall shortcut lands here from splash without going through home.
    // Always run the update gate on this screen so force/soft cannot be skipped.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureUpdateGate();
    });
  }

  Future<void> _ensureUpdateGate() async {
    if (_updateGateStarted || !mounted) return;
    _updateGateStarted = true;
    if (kDebugMode) {
      debugPrint('🔎 [UninstallRetention] Running update gate');
    }
    await ForceUpdateDialog.checkAndPrompt();
  }

  void _openTemplates({required int typeIndex, required String perk}) {
    LogEventManager.logEvent('uninstall_perk_click', {
      'perk': perk,
      'type_index': typeIndex,
    });
    // 0=photo, 1=video, 2=card — applied in HomeController.onInit
    HomeLaunchIntent.set(tab: 1, templateType: typeIndex);
    Get.offAllNamed(AppRoutes.home);
  }

  void _openReminders() {
    LogEventManager.logEvent('uninstall_perk_click', {'perk': 'reminders'});
    HomeLaunchIntent.set(tab: 2);
    Get.offAllNamed(AppRoutes.home);
  }

  void _openAgeCalculator() {
    LogEventManager.logEvent('uninstall_perk_click', {
      'perk': 'age_calculator',
    });
    HomeLaunchIntent.set(tab: 0, ageCalculator: true);
    Get.offAllNamed(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(5.w, 4.h, 5.w, 8.h),
          child: DynamicAdWidget(adLabel: ADLabelKey.uninstallRetentionNative),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 4.h),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () {
                    logBackClick();
                    Get.back();
                  },
                  child: Padding(
                    padding: EdgeInsets.all(6.r),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20.r,
                      color: AppColors.blackColor,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    children: [
                      SizedBox(height: 12.h),
                      CommonText.text(
                        title: 'Wait! Before You Go...',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.blackColor,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 6.h),
                      CommonText.text(
                        title:
                            "We'd hate to see you leave. Here's what\nyou'll miss out on:",
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        textColor: AppColors.blackColor.withValues(alpha: 0.55),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 24.h),

                      Container(
                        padding: EdgeInsets.all(14.r),
                        decoration: BoxDecoration(
                          color: AppColors.reminderCardBg,
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Column(
                          children: [
                            _PerkRow(
                              icon: Icons.auto_awesome_rounded,
                              title: 'AI Birthday Photos',
                              subtitle:
                                  'Create studio-quality memories in seconds',
                              onTap: () => _openTemplates(
                                typeIndex: 0,
                                perk: 'ai_birthday_photos',
                              ),
                            ),
                            SizedBox(height: 12.h),
                            _PerkRow(
                              icon: Icons.movie_creation_rounded,
                              title: 'AI Birthday Videos',
                              subtitle: 'Cinematic 4K celebration reels',
                              onTap: () => _openTemplates(
                                typeIndex: 1,
                                perk: 'ai_birthday_videos',
                              ),
                            ),
                            SizedBox(height: 12.h),
                            _PerkRow(
                              icon: Icons.notifications_active_rounded,
                              title: 'Smart Birthday Reminders',
                              subtitle: 'Never miss a loved one’s special day',
                              onTap: () => _openReminders(),
                            ),
                            SizedBox(height: 12.h),
                            _PerkRow(
                              icon: Icons.card_giftcard_rounded,
                              title: 'Personalized Greeting Cards',
                              subtitle:
                                  'Custom cards, wishes & captions ready to share',
                              onTap: () => _openTemplates(
                                typeIndex: 2,
                                perk: 'greeting_cards',
                              ),
                            ),
                            SizedBox(height: 12.h),
                            _PerkRow(
                              icon: Icons.calculate_rounded,
                              title: 'Age Calculator',
                              subtitle: 'Exact age, next birthday & live stats',
                              onTap: () => _openAgeCalculator(),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),

                      CommonButton.primary(
                        onTap: () {
                          LogEventManager.logEvent('uninstall_stay_click');
                          Get.offAllNamed(AppRoutes.home);
                        },
                        title: 'Stay & Keep Creating',
                      ),
                      SizedBox(height: 12.h),
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logEvent('uninstall_continue_click');
                          Get.toNamed(AppRoutes.uninstallReason);
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: 8.h,
                            horizontal: 16.w,
                          ),
                          child: CommonText.text(
                            title: 'Continue to Uninstall',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            textColor: AppColors.blackColor.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PerkRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40.r,
            height: 40.r,
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20.r, color: AppColors.whiteColor),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonText.text(
                  title: title,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  textColor: AppColors.blackColor,
                ),
                SizedBox(height: 2.h),
                CommonText.text(
                  title: subtitle,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.55),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 20.r,
            color: AppColors.blackColor.withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }
}
