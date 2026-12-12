import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../constant/app_assets.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_autoplay_video.dart';
import '../../utils/common_button.dart';
import '../../utils/share_helper.dart';
import '../../utils/share_texts.dart';

class ResultPreviewScreen extends StatefulWidget {
  final String? resultUrl;

  /// Opened from an anniversary result → anni_result_detail_screen ad.
  final bool isAnniversary;

  /// Picks the share message (and the file type for a video).
  final bool isVideo;
  final bool isCard;

  const ResultPreviewScreen({
    super.key,
    this.resultUrl,
    this.isAnniversary = false,
    this.isVideo = false,
    this.isCard = false,
  });

  @override
  State<ResultPreviewScreen> createState() => _ResultPreviewScreenState();
}

class _ResultPreviewScreenState extends State<ResultPreviewScreen>
    with ScreenAnalyticsMixin<ResultPreviewScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.resultPreview;

  /// Flow prefix for the back button ad key.
  String get _flowKey => widget.isAnniversary
      ? 'anni'
      : widget.isCard
      ? 'card'
      : widget.isVideo
      ? 'video'
      : 'photo';

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.flowButton(_flowKey, 'result_detail_back'),
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              children: [
                SizedBox(height: 8.h),

                // Top Bar: Back only (no Home here: the result isn't saved
                // yet, so leaving goes through the result screen's dialog).
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        logBackClick();
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.flowButton(
                            _flowKey,
                            'result_detail_back',
                          ),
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
                        (widget.resultUrl != null &&
                                widget.resultUrl!.isNotEmpty)
                            ? (widget.resultUrl!.toLowerCase().endsWith('.mp4')
                                  ? CommonAutoPlayVideo(
                                      videoUrl: widget.resultUrl!,
                                      enableTapToToggle: true,
                                    )
                                  : InteractiveViewer(
                                      minScale: 1,
                                      maxScale: 4,
                                      clipBehavior: Clip.hardEdge,
                                      child: SizedBox.expand(
                                        child: CachedNetworkImage(
                                          imageUrl: widget.resultUrl!,
                                          fit: BoxFit.cover,
                                          alignment: Alignment.center,
                                          placeholder: (_, _) =>
                                              Shimmer.fromColors(
                                                baseColor: const Color(
                                                  0xFFD6D6E0,
                                                ),
                                                highlightColor: const Color(
                                                  0xFFF5F5FA,
                                                ),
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
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 16.h),
                CommonButton.primary(
                  onTap: () {
                    if (ShareHelper.isSharing) return;
                    LogEventManager.logClick(
                      AnalyticsScreen.resultPreview,
                      'share',
                    );
                    final url = widget.resultUrl ?? '';
                    final isVideo =
                        widget.isVideo || url.toLowerCase().endsWith('.mp4');
                    // The result file + its feature message + the app link.
                    ShareHelper.shareNetworkMedia(
                      url: url,
                      isVideo: isVideo,
                      text: ShareTexts.forResult(
                        isVideo: isVideo,
                        isCard: widget.isCard,
                        isAnniversary: widget.isAnniversary,
                      ),
                    );
                  },
                  title: 'share'.tr,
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
              adLabel: widget.isAnniversary
                  ? ADLabelKey.anniResultDetailScreen
                  : (widget.resultUrl?.toLowerCase().contains('.mp4') == true)
                  ? ADLabelKey.videoResultDetailScreen
                  : ADLabelKey.photoResultDetailScreen,
            ),
          ),
        ),
      ),
    );
  }
}
