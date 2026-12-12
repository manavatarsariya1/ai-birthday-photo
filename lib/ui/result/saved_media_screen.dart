import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../controllers/creation/creation_controller.dart';
import '../../controllers/home/home_controller.dart';
import '../../constant/app_strings.dart';
import '../../data/models/creation_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/social_share_helper.dart';
import '../../utils/share_texts.dart';

/// Shown right after a photo / video / card is saved: preview plus quick
/// share to Instagram, Facebook, WhatsApp or the system sheet.
/// Back and Home both return to the Home screen.
class SavedMediaScreen extends StatefulWidget {
  final CreationItemModel item;

  const SavedMediaScreen({super.key, required this.item});

  @override
  State<SavedMediaScreen> createState() => _SavedMediaScreenState();
}

class _SavedMediaScreenState extends State<SavedMediaScreen>
    with ScreenAnalyticsMixin<SavedMediaScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.savedMedia;

  @override
  Map<String, dynamic>? get analyticsViewParams => {'type': widget.item.type};

  VideoPlayerController? _video;

  bool get _isVideo => widget.item.type == 'video';

  @override
  void initState() {
    super.initState();
    if (_isVideo && File(widget.item.path).existsSync()) {
      _video = VideoPlayerController.file(File(widget.item.path))
        ..setLooping(true)
        ..initialize().then((_) {
          if (!mounted) return;
          setState(() {});
          _video?.play();
        });
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  void _goHome() {
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().selectedTabIndex.value = 0;
    }
    Get.until(
      (route) => route.settings.name == AppRoutes.home || route.isFirst,
    );
  }

  void _shareTo(SocialApp app) {
    LogEventManager.logEvent('saved_media_share_${app.name}_click');
    SocialShareHelper.shareToApp(
      app: app,
      path: widget.item.path,
      isVideo: _isVideo,
      text: ShareTexts.forCreation(widget.item),
    );
  }

  void _shareSheet() {
    LogEventManager.logEvent('saved_media_share_click');
    final controller = Get.isRegistered<CreationController>()
        ? Get.find<CreationController>()
        : Get.put(CreationController());
    // This screen logs its own share event above.
    controller.shareCreation(widget.item, logEvent: false);
  }

  /// Flow prefix for the back / home button ad keys.
  String get _flowKey => widget.item.isAnniversary
      ? 'anni'
      : widget.item.type == 'card'
      ? 'card'
      : _isVideo
      ? 'video'
      : 'photo';

  /// Back / Home: back_home_button_ad (`<flow>_share_back` /
  /// `<flow>_share_home`), then Home.
  void _goHomeWithAd(String suffix) {
    ADService.showBackHomeButtonAd(
      buttonKey: ADLabelKey.flowButton(_flowKey, suffix),
      onProceed: _goHome,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHomeWithAd('share_back');
      },
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: Column(
          children: [
            // ── Top bar: Back | Title | Home ─────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      logBackClick();
                      _goHomeWithAd('share_back');
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.all(6.r),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.r,
                        color: AppColors.blackColor,
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Expanded(
                    child: CommonText.text(
                      title: AppStrings.download,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      LogEventManager.logClick(
                        AnalyticsScreen.savedMedia,
                        'home',
                      );
                      _goHomeWithAd('share_home');
                    },
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: EdgeInsets.all(6.r),
                      child: Icon(
                        Icons.home_outlined,
                        size: 24.r,
                        color: AppColors.blackColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Preview ──────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: _buildPreview(),
                  ),
                ),
              ),
            ),

            // ── Share to apps ────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  Expanded(
                    child: _ShareTile(
                      svg: _instagramSvg,
                      label: SocialApp.instagram.label,
                      onTap: () => _shareTo(SocialApp.instagram),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _ShareTile(
                      svg: _facebookSvg,
                      label: SocialApp.facebook.label,
                      onTap: () => _shareTo(SocialApp.facebook),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _ShareTile(
                      svg: _whatsappSvg,
                      label: SocialApp.whatsapp.label,
                      onTap: () => _shareTo(SocialApp.whatsapp),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),

            // ── Share (system sheet) ─────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
              child: CommonButton.primary(
                title: AppStrings.share,
                onTap: _shareSheet,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview() {
    final file = File(widget.item.path);
    if (!file.existsSync()) {
      return Container(color: AppColors.reminderCardBg, width: double.infinity);
    }
    if (_isVideo) {
      final video = _video;
      if (video == null || !video.value.isInitialized) {
        return Container(
          color: AppColors.reminderCardBg,
          width: double.infinity,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(
            color: AppColors.primaryPink,
            strokeWidth: 2.4,
          ),
        );
      }
      return GestureDetector(
        onTap: () {
          LogEventManager.logClick(AnalyticsScreen.savedMedia, 'video_toggle', {
            'action': video.value.isPlaying ? 'pause' : 'play',
          });
          setState(() {
            video.value.isPlaying ? video.pause() : video.play();
          });
        },
        child: AspectRatio(
          aspectRatio: video.value.aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              VideoPlayer(video),
              if (!video.value.isPlaying)
                Center(
                  child: Container(
                    width: 52.r,
                    height: 52.r,
                    decoration: BoxDecoration(
                      color: AppColors.blackColor.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 32.r,
                      color: AppColors.whiteColor,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    // Pinch with two fingers to zoom in / out, inside the same box (the
    // rounded preview clips it). Can't go smaller than the normal size.
    return InteractiveViewer(
      minScale: 1,
      maxScale: 4,
      clipBehavior: Clip.hardEdge,
      child: Image.file(file, fit: BoxFit.contain),
    );
  }
}

class _ShareTile extends StatelessWidget {
  final String svg;
  final String label;
  final VoidCallback onTap;

  const _ShareTile({
    required this.svg,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 64.h,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.backgroundColor,
              borderRadius: BorderRadius.circular(16.r),
            ),
            child: SvgPicture.string(svg, width: 30.r, height: 30.r),
          ),
          SizedBox(height: 8.h),
          CommonText.text(
            title: label,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            textColor: AppColors.blackColor,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

const String _instagramSvg = '''
<svg viewBox="0 0 24 24" fill="none" stroke="#1A151A" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
  <rect x="3" y="3" width="18" height="18" rx="5"/>
  <circle cx="12" cy="12" r="4"/>
  <circle cx="17.3" cy="6.7" r="1.1" fill="#1A151A" stroke="none"/>
</svg>
''';

const String _facebookSvg = '''
<svg viewBox="0 0 24 24" fill="none" stroke="#1A151A" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
  <rect x="3" y="3" width="18" height="18" rx="5"/>
  <path d="M15.5 7.5h-1.6c-1.3 0-2.2.9-2.2 2.2V21"/>
  <path d="M9.3 13h5.4"/>
</svg>
''';

const String _whatsappSvg = '''
<svg viewBox="0 0 24 24" fill="none" stroke="#1A151A" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">
  <path d="M12 3a9 9 0 0 0-7.7 13.6L3 21l4.5-1.2A9 9 0 1 0 12 3z"/>
  <path d="M9.1 8.3c.3-.5.6-.5.9-.5.3 0 .5.4.8 1.1.2.5-.3 1-.6 1.3.5 1.1 1.4 2 2.5 2.5.3-.3.8-.9 1.3-.6.6.3 1.2.6 1.2.9 0 .4-.1.8-.6 1.1-.7.4-1.6.5-3-.2-1.5-.8-2.7-2-3.4-3.4-.6-1.3-.6-2.2-.1-2.9z" fill="#1A151A" stroke="none"/>
</svg>
''';
