import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../controllers/caption/caption_controller.dart';
import '../../data/models/caption_models.dart';
import '../../routes/app_routes.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../services/paywall_flow_service.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import 'caption_detail_screen.dart';

class CaptionScreen extends StatefulWidget {
  const CaptionScreen({super.key});

  @override
  State<CaptionScreen> createState() => _CaptionScreenState();
}

class _CaptionScreenState extends State<CaptionScreen>
    with ScreenAnalyticsMixin<CaptionScreen> {
  late final controller = Get.put(CaptionController());

  static const String _nameSheet = 'caption_name_sheet';

  @override
  String get analyticsScreenName => AnalyticsScreen.caption;

  void _showPersonalizeSheet(
    BuildContext context,
    CaptionController controller,
    CaptionCategoryModel category,
  ) {
    final nameController = TextEditingController();
    final nameFocusNode = FocusNode();
    String? errorText;

    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setModalState) {
          // Get.bottomSheet already lifts the sheet above the keyboard, so no
          // extra keyboard padding here (adding it again pushed the sheet up
          // by twice the keyboard height).
          final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
          return SafeArea(
            top: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                20.w,
                12.h,
                20.w,
                keyboardInset > 0 ? 12.h : 16.h,
              ),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              ),
              // Scrolls instead of overflowing on short screens with the
              // keyboard open.
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: AppColors.borderColor,
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              CommonText.text(
                                title: AppStrings.forCategory(
                                  category.shortName,
                                ),
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                textColor: AppColors.blackColor,
                              ),
                              SizedBox(height: 2.h),
                              CommonText.text(
                                title: AppStrings.enterNameToPersonalize,
                                fontSize: 11.5,
                                textColor: AppColors.blackColor.withValues(
                                  alpha: 0.55,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            LogEventManager.logClick(_nameSheet, 'close');
                            Get.back();
                          },
                          child: Container(
                            width: 28.r,
                            height: 28.r,
                            decoration: const BoxDecoration(
                              color: AppColors.backgroundColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.close,
                              size: 16.r,
                              color: AppColors.blackColor.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16.h),
                    CommonText.text(
                      title: AppStrings.enterName,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      textColor: AppColors.blackColor,
                    ),
                    SizedBox(height: 6.h),
                    TextField(
                      controller: nameController,
                      focusNode: nameFocusNode,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'^\s+')),
                        LengthLimitingTextInputFormatter(30),
                      ],
                      onChanged: (_) {
                        if (errorText != null) {
                          setModalState(() => errorText = null);
                        }
                      },
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14.sp,
                        color: AppColors.blackColor,
                      ),
                      decoration: InputDecoration(
                        hintText: AppStrings.nameHintAlice,
                        hintStyle: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14.sp,
                          color: AppColors.blackColor.withValues(alpha: 0.35),
                        ),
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
                    if (errorText != null) ...[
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
                              title: errorText!,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              textColor: AppColors.errorColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: 16.h),
                    CommonButton.primary(
                      title: AppStrings.generateCaption,
                      onTap: () {
                        LogEventManager.logClick(_nameSheet, 'generate', {
                          'category': category.id,
                        });
                        final trimmed = nameController.text.trim();
                        if (trimmed.isEmpty) {
                          setModalState(
                            () => errorText = AppStrings.pleaseEnterAName,
                          );
                          nameFocusNode.requestFocus();
                          return;
                        }
                        controller.fetchCaptions(
                          categoryId: category.id,
                          name: trimmed,
                        );
                        Get.back();
                        Get.to(
                          () => CaptionDetailScreen(title: category.title),
                        );
                      },
                    ),
                    // Hidden for premium users (live RevenueCat status).
                    Obx(
                      () => ADService.isSubscribed()
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: EdgeInsets.only(top: 12.h),
                              child: GestureDetector(
                                onTap: () {
                                  LogEventManager.logClick(
                                    _nameSheet,
                                    'upgrade',
                                  );
                                  Get.back();
                                  PaywallFlowService.openInApp();
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14.w,
                                    vertical: 10.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.backgroundColor,
                                    borderRadius: BorderRadius.circular(30.r),
                                    border: Border.all(
                                      color: AppColors.sourceCardBorderPink,
                                      width: 1.r,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 28.r,
                                        height: 28.r,
                                        decoration: const BoxDecoration(
                                          gradient: AppColors.primaryGradient,
                                          shape: BoxShape.circle,
                                        ),
                                        padding: EdgeInsets.all(6.r),
                                        child: SvgPicture.asset(
                                          AppAssets.icPremiumCrown,
                                          colorFilter: const ColorFilter.mode(
                                            AppColors.whiteColor,
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 10.w),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: CommonText.text(
                                                    title:
                                                        AppStrings.upgradeToPro,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    textColor:
                                                        AppColors.blackColor,
                                                  ),
                                                ),
                                                SizedBox(width: 6.w),
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 6.w,
                                                    vertical: 2.h,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFFFD60A,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10.r,
                                                        ),
                                                  ),
                                                  child: CommonText.text(
                                                    title: AppStrings.off50,
                                                    fontSize: 8.5,
                                                    fontWeight: FontWeight.w700,
                                                    textColor:
                                                        AppColors.blackColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            CommonText.text(
                                              title: AppStrings
                                                  .forMoreUniqueCaption,
                                              fontSize: 10,
                                              textColor: AppColors.blackColor
                                                  .withValues(alpha: 0.55),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(width: 6.w),
                                      CommonText.text(
                                        title: '${AppStrings.claim} >',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        textColor: AppColors.primaryPink,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
      backgroundColor: AppColors.transparentColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(height: 16.h),

            // ── Top Bar ─────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      logBackClick();
                      Get.back();
                    },
                    child: Padding(
                      padding: EdgeInsets.all(4.r),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.r,
                        color: AppColors.blackColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Flexible(
                    child: CommonText.text(
                      title: AppStrings.birthdayCaptionTitle,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 14.h),

            // ── Segmented Tab: Birthday Caption | Saved Caption ─
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Container(
                height: 42.h,
                padding: EdgeInsets.all(4.r),
                decoration: BoxDecoration(
                  color: AppColors.backgroundColor,
                  borderRadius: BorderRadius.circular(30.r),
                ),
                child: Obx(() {
                  final selected = controller.selectedTabIndex.value;
                  return Stack(
                    children: [
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeInOut,
                        alignment: Alignment(selected == 0 ? -1.0 : 1.0, 0.0),
                        child: FractionallySizedBox(
                          widthFactor: 0.5,
                          heightFactor: 1.0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppColors.whiteColor,
                              borderRadius: BorderRadius.circular(26.r),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.05,
                                  ),
                                  blurRadius: 6.r,
                                  offset: Offset(0, 2.h),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => controller.onTabChanged(0),
                              behavior: HitTestBehavior.opaque,
                              // Fixed-height pill: long labels shrink to
                              // one line instead of wrapping.
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: CommonText.text(
                                      title: AppStrings.birthdayCaptionTitle,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      maxLines: 1,
                                      textColor: selected == 0
                                          ? AppColors.blackColor
                                          : AppColors.blackColor.withValues(
                                              alpha: 0.55,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => controller.onTabChanged(1),
                              behavior: HitTestBehavior.opaque,
                              child: Center(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: CommonText.text(
                                      title: AppStrings.savedCaption,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      maxLines: 1,
                                      textColor: selected == 1
                                          ? AppColors.blackColor
                                          : AppColors.blackColor.withValues(
                                              alpha: 0.55,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }),
              ),
            ),

            SizedBox(height: 16.h),

            // ── Tab Content ─────────────────────────────────────
            Expanded(
              child: Obx(() {
                if (controller.selectedTabIndex.value == 1) {
                  if (controller.savedCaptions.isEmpty) {
                    return Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: CommonText.text(
                              title: AppStrings.noSavedCaptions,
                              textAlign: TextAlign.center,
                              fontSize: 14,
                              textColor: AppColors.blackColor.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 0.h),
                          child: const DynamicAdWidget(
                            adLabel: ADLabelKey.captionSavedBottomAd,
                          ),
                        ),
                      ],
                    );
                  }
                  final total = controller.savedCaptions.length;
                  final adInsertIndex = total >= 3 ? 3 : total;
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
                    physics: const ClampingScrollPhysics(),
                    itemCount: total + 1,
                    separatorBuilder: (_, _) => SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      if (index == adInsertIndex) {
                        return const DynamicAdWidget(
                          adLabel: ADLabelKey.captionSavedBottomAd,
                        );
                      }
                      final itemIndex = index > adInsertIndex
                          ? index - 1
                          : index;
                      return CaptionCardWidget(
                        item: controller.savedCaptions[itemIndex],
                        controller: controller,
                      );
                    },
                  );
                }

                if (controller.isLoadingCategories.value &&
                    controller.categories.isEmpty) {
                  return GridView.builder(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10.w,
                      mainAxisSpacing: 10.h,
                      childAspectRatio: 0.88,
                    ),
                    itemBuilder: (_, _) => Shimmer.fromColors(
                      baseColor: const Color(0xFFE6E6EC),
                      highlightColor: const Color(0xFFF7F7FA),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primaryPink,
                  onRefresh: controller.fetchCategories,
                  child: GridView.builder(
                    padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    itemCount: controller.categories.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10.w,
                      mainAxisSpacing: 10.h,
                      childAspectRatio: 0.88,
                    ),
                    itemBuilder: (context, index) {
                      final cat = controller.categories[index];
                      return GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(
                            AnalyticsScreen.caption,
                            'category_item',
                            {'category': cat.id, 'index': index},
                          );
                          ADService.showInterstitialOnCondition(
                            adLabel: ADLabelKey.captionToolTap,
                            onProceed: () =>
                                _showPersonalizeSheet(context, controller, cat),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 6.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: cat.bgColor,
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Flexible: in the fixed-ratio grid cell the
                              // icon shrinks if a 2-line title needs room.
                              if (cat.icon.isNotEmpty)
                                Flexible(
                                  child: CachedNetworkImage(
                                    imageUrl: cat.icon,
                                    width: 72.r,
                                    height: 72.r,
                                    fit: BoxFit.contain,
                                    placeholder: (_, _) => Shimmer.fromColors(
                                      baseColor: const Color(0xFFE6E6EC),
                                      highlightColor: const Color(0xFFF7F7FA),
                                      child: Container(
                                        width: 72.r,
                                        height: 72.r,
                                        decoration: const BoxDecoration(
                                          color: AppColors.whiteColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, _, _) => Icon(
                                      Icons.auto_awesome,
                                      size: 28.r,
                                      color: AppColors.primaryPink,
                                    ),
                                  ),
                                ),
                              SizedBox(height: 3.h),
                              CommonText.text(
                                title: cat.title.replaceFirst(' ', '\n'),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                textColor: AppColors.blackColor,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
