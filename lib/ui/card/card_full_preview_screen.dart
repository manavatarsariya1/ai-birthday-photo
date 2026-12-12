import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../constant/app_assets.dart';
import '../../controllers/card/card_creation_controller.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_svg_image.dart';
import '../../utils/share_helper.dart';
import '../../utils/share_texts.dart';

class CardFullPreviewScreen extends StatefulWidget {
  const CardFullPreviewScreen({super.key});

  @override
  State<CardFullPreviewScreen> createState() => _CardFullPreviewScreenState();
}

class _CardFullPreviewScreenState extends State<CardFullPreviewScreen>
    with ScreenAnalyticsMixin<CardFullPreviewScreen> {
  late final controller = Get.find<CardCreationController>();

  @override
  String get analyticsScreenName => AnalyticsScreen.cardFullPreview;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.flowButton('card', 'result_detail_back'),
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        logBackClick();
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.flowButton(
                            'card',
                            'result_detail_back',
                          ),
                          onProceed: () => Get.back(),
                        );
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
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        LogEventManager.logClick(
                          AnalyticsScreen.cardFullPreview,
                          'home',
                        );
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.flowButton(
                            'card',
                            'result_detail_home',
                          ),
                          onProceed: () => Get.offAllNamed(AppRoutes.home),
                        );
                      },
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
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 18.h),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        controller.templateImageUrl.value.startsWith('http')
                            ? Image.network(
                                controller.templateImageUrl.value,
                                fit: BoxFit.cover,
                              )
                            : Image.asset(
                                AppAssets.templatesSample,
                                fit: BoxFit.cover,
                              ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 12.h),
                child: CommonButton.primary(
                  onTap: () {
                    if (ShareHelper.isSharing) return;
                    LogEventManager.logClick(
                      AnalyticsScreen.cardFullPreview,
                      'share',
                    );
                    // Card image + card message + the app link.
                    ShareHelper.shareNetworkMedia(
                      url: controller.templateImageUrl.value,
                      isVideo: false,
                      text: ShareTexts.card,
                    );
                  },
                  title: 'share'.tr,
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 4.h),
                child: DynamicAdWidget(
                  adLabel: ADLabelKey.cardResultDetailScreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
