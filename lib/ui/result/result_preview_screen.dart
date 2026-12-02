import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_autoplay_video.dart';
import '../../utils/common_button.dart';
import '../../utils/common_svg_image.dart';
import '../../utils/common_text.dart';
import '../../utils/share_helper.dart';

class ResultPreviewScreen extends StatelessWidget {
  final String? resultUrl;
  final bool showWatermark;
  final VoidCallback onRemoveWatermark;

  const ResultPreviewScreen({
    super.key,
    this.resultUrl,
    required this.showWatermark,
    required this.onRemoveWatermark,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.whiteColor,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Column(
            children: [
              SizedBox(height: 8.h),

              // Top Bar: Back, Home, Delete
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Padding(
                      padding: EdgeInsets.all(4.r),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.r,
                        color: AppColors.blackColor,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.offAllNamed(AppRoutes.home),
                    child: Padding(
                      padding: EdgeInsets.all(6.r),
                      child: CommonSvgImage(
                        imagePath: AppAssets.icHome,
                        width: 19.r,
                        height: 19.r,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 12.h),

              // Full Preview Image with Watermark
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18.r),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      (resultUrl != null && resultUrl!.isNotEmpty)
                          ? (resultUrl!.toLowerCase().endsWith('.mp4')
                              ? CommonAutoPlayVideo(
                                  videoUrl: resultUrl!,
                                  enableTapToToggle: true,
                                )
                              : InteractiveViewer(
                                  minScale: 1,
                                  maxScale: 4,
                                  clipBehavior: Clip.hardEdge,
                                  child: SizedBox.expand(
                                    child: CachedNetworkImage(
                                      imageUrl: resultUrl!,
                                      fit: BoxFit.cover,
                                      alignment: Alignment.center,
                                      placeholder: (_, _) =>
                                          Shimmer.fromColors(
                                        baseColor: const Color(0xFFD6D6E0),
                                        highlightColor:
                                            const Color(0xFFF5F5FA),
                                        child: Container(
                                          color: AppColors.whiteColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                ))
                          : InteractiveViewer(
                              minScale: 1,
                              maxScale: 4,
                              clipBehavior: Clip.hardEdge,
                              child: SizedBox.expand(
                                child: Image.asset(
                                  AppAssets.templatesSample,
                                  fit: BoxFit.cover,
                                  alignment: Alignment.center,
                                ),
                              ),
                            ),
                      if (showWatermark)
                        Positioned(
                          right: 6.w,
                          bottom: 6.h,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onRemoveWatermark,
                            child: Padding(
                              padding: EdgeInsets.only(
                                top: 8.r,
                                right: 8.r,
                                left: 4.w,
                                bottom: 4.h,
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 6.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.blackColor.withValues(
                                        alpha: 0.45,
                                      ),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: CommonText.text(
                                      title: AppStrings.appName,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      textColor: AppColors.whiteColor,
                                    ),
                                  ),
                                  Positioned(
                                    top: -6.r,
                                    right: -6.r,
                                    child: Container(
                                      width: 18.r,
                                      height: 18.r,
                                      decoration: const BoxDecoration(
                                        color: AppColors.whiteColor,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.close,
                                        size: 12.r,
                                        color: AppColors.blackColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              SizedBox(height: 16.h),
              CommonButton.primary(
                onTap: () {
                  if (ShareHelper.isSharing) return;
                  ShareHelper.shareText(
                    'Check out my creation made with AI Birthday!',
                  );
                },
                title: 'Share',
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w),
          child: DynamicAdWidget(
            adLabel: (resultUrl?.toLowerCase().contains('.mp4') == true)
                ? ADLabelKey.videoResultDetailScreen
                : ADLabelKey.photoResultDetailScreen,
          ),
        ),
      ),
    );
  }
}
