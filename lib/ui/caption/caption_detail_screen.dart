import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../controllers/caption/caption_controller.dart';
import '../../data/models/caption_models.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_text.dart';

class CaptionDetailScreen extends StatefulWidget {
  final String title;

  const CaptionDetailScreen({super.key, required this.title});

  @override
  State<CaptionDetailScreen> createState() => _CaptionDetailScreenState();
}

class _CaptionDetailScreenState extends State<CaptionDetailScreen>
    with ScreenAnalyticsMixin<CaptionDetailScreen> {
  late final controller = Get.find<CaptionController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.captionDetail;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnCaptionDetailBack,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          bottom: false,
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
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.btnCaptionDetailBack,
                          onProceed: () => Get.back(),
                        );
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
                        title: widget.title,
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

              // ── Captions List ───────────────────────────────────
              Expanded(
                child: Obx(() {
                  if (controller.isLoadingCaptions.value &&
                      controller.generatedCaptions.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryPink,
                      ),
                    );
                  }

                  return NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.pixels >=
                              notification.metrics.maxScrollExtent - 200 &&
                          controller.hasMoreCaptions &&
                          !controller.isLoadingMoreCaptions.value) {
                        controller.fetchCaptions(loadMore: true);
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
                      physics: const ClampingScrollPhysics(),
                      itemCount:
                          controller.generatedCaptions.length +
                          1 +
                          (controller.isLoadingMoreCaptions.value ? 1 : 0),
                      separatorBuilder: (_, _) => SizedBox(height: 12.h),
                      itemBuilder: (context, index) {
                        final total = controller.generatedCaptions.length;
                        final adInsertIndex = total >= 3 ? 3 : total;
                        if (index == adInsertIndex) {
                          return const DynamicAdWidget(
                            adLabel: ADLabelKey.captionDetailBottomAd,
                          );
                        }
                        final itemIndex = index > adInsertIndex
                            ? index - 1
                            : index;
                        if (itemIndex >= total) {
                          return Padding(
                            padding: EdgeInsets.symmetric(vertical: 12.h),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primaryPink,
                              ),
                            ),
                          );
                        }
                        return CaptionCardWidget(
                          item: controller.generatedCaptions[itemIndex],
                          controller: controller,
                        );
                      },
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CaptionCardWidget extends StatelessWidget {
  final CaptionItemModel item;
  final CaptionController controller;

  const CaptionCardWidget({
    super.key,
    required this.item,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
      decoration: BoxDecoration(
        color: AppColors.captionCardBg,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommonText.text(
            title: item.text,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            textColor: AppColors.blackColor.withValues(alpha: 0.85),
            maxLines: 6,
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              _ActionIconCircle(
                icon: item.isFavorite
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                iconColor: item.isFavorite
                    ? AppColors.primaryPink
                    : AppColors.blackColor.withValues(alpha: 0.7),
                onTap: () => controller.toggleFavorite(item),
              ),
              SizedBox(width: 10.w),
              _ActionIconCircle(
                icon: Icons.copy_rounded,
                iconColor: AppColors.blackColor.withValues(alpha: 0.7),
                onTap: () => controller.copyCaption(item.text),
              ),
              SizedBox(width: 10.w),
              _ActionIconCircle(
                icon: Icons.share_rounded,
                iconColor: AppColors.blackColor.withValues(alpha: 0.7),
                onTap: () => controller.shareCaption(item.text),
              ),
              SizedBox(width: 10.w),
              GestureDetector(
                onTap: () => controller.shareToWhatsApp(item.text),
                child: Container(
                  width: 40.r,
                  height: 40.r,
                  decoration: const BoxDecoration(
                    color: AppColors.whiteColor,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.string(
                    '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 21l1.65-3.8a9 9 0 1 1 3.4 2.9L3 21"/><path d="M9 10a.5.5 0 0 0 1 0V9a.5.5 0 0 0-1 0v1a5 5 0 0 0 5 5h1a.5.5 0 0 0 0-1h-1a.5.5 0 0 0 0 1"/></svg>',
                    width: 22.r,
                    height: 22.r,
                    colorFilter: ColorFilter.mode(
                      AppColors.blackColor.withValues(alpha: 0.7),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionIconCircle extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _ActionIconCircle({
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40.r,
        height: 40.r,
        decoration: const BoxDecoration(
          color: AppColors.whiteColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 22.r, color: iconColor),
      ),
    );
  }
}
