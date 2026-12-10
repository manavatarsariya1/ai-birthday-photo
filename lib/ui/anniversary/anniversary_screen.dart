import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../controllers/anniversary/anniversary_controller.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_shimmer_box.dart';
import '../../utils/common_text.dart';
import '../templates/widgets/template_sheets.dart';
import '../templates/widgets/template_peek_preview.dart';
import '../templates/widgets/template_tag_badge.dart';

class AnniversaryScreen extends StatefulWidget {
  const AnniversaryScreen({super.key});

  @override
  State<AnniversaryScreen> createState() => _AnniversaryScreenState();
}

class _AnniversaryScreenState extends State<AnniversaryScreen>
    with ScreenAnalyticsMixin<AnniversaryScreen> {
  late final controller = Get.put(AnniversaryController());

  @override
  String get analyticsScreenName => AnalyticsScreen.anniversary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      body: SafeArea(
        child: Column(
          children: [
            // â”€â”€ AppBar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              child: Row(
                children: [
                  GestureDetector(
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
                  SizedBox(width: 8.w),
                  CommonText.text(
                    title: 'toolAnniversary'.tr,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    textColor: AppColors.blackColor,
                  ),
                ],
              ),
            ),

            // â”€â”€ Milestone Chips â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            SizedBox(
              height: 36.h,
              child: Obx(() {
                final cats = controller.categories;
                if (controller.isLoading.value && cats.isEmpty) {
                  return ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 4,
                    separatorBuilder: (_, _) => SizedBox(width: 8.w),
                    itemBuilder: (_, _) => SizedBox(
                      width: 86.w,
                      child: CommonShimmerBox(borderRadius: 9999.r),
                    ),
                  );
                }
                if (cats.isEmpty) return const SizedBox.shrink();
                return SingleChildScrollView(
                  controller: controller.categoryScrollController,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  physics: const ClampingScrollPhysics(),
                  child: Row(
                    children: List.generate(cats.length, (i) {
                      return Padding(
                        padding: EdgeInsets.only(
                          right: i < cats.length - 1 ? 8.w : 0,
                        ),
                        child: Builder(
                          builder: (pillContext) {
                            return Obx(() {
                              final isActive =
                                  controller.selectedCategoryIndex.value == i;
                              if (isActive) {
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (pillContext.mounted) {
                                    Scrollable.ensureVisible(
                                      pillContext,
                                      alignment: 0.5,
                                      duration: const Duration(
                                        milliseconds: 280,
                                      ),
                                      curve: Curves.easeOut,
                                    );
                                  }
                                });
                              }
                              return GestureDetector(
                                onTap: () {
                                  LogEventManager.logClick(
                                    AnalyticsScreen.anniversary,
                                    'category_tab',
                                    {'index': i},
                                  );
                                  controller.onCategoryChanged(i);
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (pillContext.mounted) {
                                      Scrollable.ensureVisible(
                                        pillContext,
                                        alignment: 0.5,
                                        duration: const Duration(
                                          milliseconds: 280,
                                        ),
                                        curve: Curves.easeOut,
                                      );
                                    }
                                  });
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 18.w,
                                    vertical: 8.h,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isActive
                                        ? AppColors.primaryGradient
                                        : null,
                                    color: isActive
                                        ? null
                                        : AppColors.whiteColor,
                                    borderRadius: BorderRadius.circular(9999.r),
                                    border: Border.all(
                                      color: isActive
                                          ? AppColors.transparentColor
                                          : AppColors.borderColor,
                                      width: 1.r,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: CommonText.text(
                                    title: cats[i].name,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    textColor: isActive
                                        ? AppColors.whiteColor
                                        : AppColors.blackColor,
                                  ),
                                ),
                              );
                            });
                          },
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
            SizedBox(height: 14.h),

            // â”€â”€ 2-Column Templates Grid â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragEnd: (details) {
                  final v = details.primaryVelocity ?? 0;
                  final len = controller.categories.length;
                  final curr = controller.selectedCategoryIndex.value;
                  if (v < -250 && curr < len - 1) {
                    controller.onCategoryChanged(curr + 1);
                  } else if (v > 250 && curr > 0) {
                    controller.onCategoryChanged(curr - 1);
                  }
                },
                child: Obx(() {
                  final items = controller.currentTemplates;
                  final isLoading = controller.isLoading.value;

                  if (!isLoading && items.isEmpty) {
                    return RefreshIndicator(
                      color: AppColors.primaryPink,
                      onRefresh: () => controller.fetchAnniversaryTemplates(
                        forceRefresh: true,
                      ),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: 0.55.sh,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.photo_library_outlined,
                                  size: 48.r,
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                CommonText.text(
                                  title: 'noTemplatesAvailable'.tr,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  textColor: AppColors.blackColor.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  final count = items.isNotEmpty ? items.length : 6;

                  return RefreshIndicator(
                    color: AppColors.primaryPink,
                    onRefresh: () => controller.fetchAnniversaryTemplates(
                      forceRefresh: true,
                    ),
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification.metrics.pixels >=
                            notification.metrics.maxScrollExtent - 200) {
                          controller.loadMoreAssets();
                        }
                        return false;
                      },
                      child: GridView.builder(
                        key: ValueKey(controller.selectedCategoryIndex.value),
                        scrollCacheExtent: const ScrollCacheExtent.pixels(1200),
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        ),
                        itemCount: count,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12.w,
                          mainAxisSpacing: 12.h,
                          childAspectRatio: 0.76,
                        ),
                        itemBuilder: (_, index) {
                          if (controller.isLoading.value && items.isEmpty) {
                            return const CommonShimmerBox();
                          }
                          final imageUrl = items.isNotEmpty
                              ? items[index].image
                              : '';
                          final tag = items.isNotEmpty
                              ? items[index].tagText
                              : '';
                          return GestureDetector(
                            onTap: () {
                              if (items.isNotEmpty && index < items.length) {
                                LogEventManager.logClick(
                                  AnalyticsScreen.anniversary,
                                  'template_item',
                                  {
                                    'index': index,
                                    'template_id': items[index].id,
                                  },
                                );
                                TemplateSheets.showTipsSheet(
                                  isVideo: false,
                                  template: items[index],
                                  adLabel: ADLabelKey.anniPhotoSelectSheet,
                                );
                              }
                            },
                            // Hold → full preview popup (Close / Generate).
                            onLongPress: imageUrl.startsWith('http')
                                ? () => TemplatePeekPreview.show(
                                    item: items[index],
                                    isVideo: false,
                                    source: 'anniversary',
                                    onGenerate: () =>
                                        TemplateSheets.showTipsSheet(
                                          isVideo: false,
                                          template: items[index],
                                          adLabel:
                                              ADLabelKey.anniPhotoSelectSheet,
                                        ),
                                  )
                                : null,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16.r),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  imageUrl.startsWith('http')
                                      ? CachedNetworkImage(
                                          key: ValueKey(imageUrl),
                                          imageUrl: imageUrl,
                                          fit: BoxFit.cover,
                                          memCacheWidth: 500,
                                          fadeInDuration: Duration.zero,
                                          fadeOutDuration: Duration.zero,
                                          placeholder: (_, _) =>
                                              Shimmer.fromColors(
                                                baseColor: const Color(
                                                  0xFFE6E6EC,
                                                ),
                                                highlightColor: const Color(
                                                  0xFFF7F7FA,
                                                ),
                                                child: Container(
                                                  color: AppColors.whiteColor,
                                                ),
                                              ),
                                          errorWidget: (_, _, _) => Container(
                                            color: AppColors.reminderCardBg,
                                            child: Icon(
                                              Icons.image_outlined,
                                              size: 28.r,
                                              color: AppColors.blackColor
                                                  .withValues(alpha: 0.2),
                                            ),
                                          ),
                                        )
                                      : Container(
                                          color: AppColors.reminderCardBg,
                                          child: Icon(
                                            Icons.image_outlined,
                                            size: 28.r,
                                            color: AppColors.blackColor
                                                .withValues(alpha: 0.2),
                                          ),
                                        ),
                                  TemplateTagBadge(tag: tag),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
