import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../constant/app_strings.dart';
import '../../controllers/creation/creation_controller.dart';
import '../../data/models/creation_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_birthday_dialog.dart';
import '../../utils/common_button.dart';

class CreationPreviewScreen extends StatefulWidget {
  const CreationPreviewScreen({super.key});

  @override
  State<CreationPreviewScreen> createState() => _CreationPreviewScreenState();
}

class _CreationPreviewScreenState extends State<CreationPreviewScreen>
    with ScreenAnalyticsMixin<CreationPreviewScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.creationPreview;

  // No watermark remove option here: the watermark can only be removed
  // on the result screen (before saving). Saved photos keep theirs.

  CreationItemModel? _item;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _item = Get.arguments as CreationItemModel?;
    // Opened: no more "New" badge.
    final id = _item?.id ?? '';
    final item = _item;
    if (item != null && item.isNew) {
      LogEventManager.logEvent('creation_new_open', {
        'type': item.isAnniversary ? 'anniversary' : item.type,
      });
      CreationController.markSeen(id);
    }
  }

  /// Save tap: the ad for this feature (Remote Config
  /// `*_creation_save_button`), then the gallery save.
  void _onSaveTap() {
    final item = _item;
    if (item == null || _saving) return;
    LogEventManager.logClick(AnalyticsScreen.creationPreview, 'save', {
      'type': item.type,
    });
    final adLabel = item.type == 'video'
        ? ADLabelKey.videoCreationSaveButton
        : item.type == 'card'
        ? ADLabelKey.cardCreationSaveButton
        : item.isAnniversary
        ? ADLabelKey.anniCreationSaveButton
        : ADLabelKey.photoCreationSaveButton;
    ADService.showActionAd(adLabel: adLabel, onProceed: _onSave);
  }

  /// Creations are kept inside the app; this puts one in the gallery.
  Future<void> _onSave() async {
    final item = _item;
    if (item == null || _saving || !mounted) return;
    setState(() => _saving = true);
    final ok = await CreationController.saveToGallery(item);
    LogEventManager.logEvent('creation_save_result', {
      'type': item.isAnniversary ? 'anniversary' : item.type,
      'ok': ok ? 'yes' : 'no',
    });
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) _item = item.copyWith(savedToGallery: true, isNew: false);
    });
    if (ok) {
      AppToast.showSuccess(
        item.type == 'video'
            ? AppStrings.videoSavedToGallery
            : (item.type == 'card'
                  ? AppStrings.cardSavedToGallery
                  : AppStrings.photoSavedToGallery),
      );
    } else {
      AppToast.showError('somethingWentWrong'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final controller = Get.isRegistered<CreationController>()
        ? Get.find<CreationController>()
        : Get.put(CreationController());

    return BackAdPopScope(
      buttonKey: ADLabelKey.btnCreationDetailBack,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── AppBar ────────────────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        logBackClick();
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.btnCreationDetailBack,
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
                          AnalyticsScreen.creationPreview,
                          'home',
                        );
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.btnCreationDetailHome,
                          onProceed: () => Get.offAllNamed(AppRoutes.home),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(6.r),
                        child: Icon(
                          Icons.home_outlined,
                          size: 22.r,
                          color: AppColors.blackColor,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    GestureDetector(
                      onTap: () {
                        if (item == null) return;
                        LogEventManager.logClick(
                          AnalyticsScreen.creationPreview,
                          'delete',
                          {'type': item.type},
                        );
                        CommonBirthdayDialog.show(
                          type: BirthdayDialogType.delete,
                          analyticsKey: 'creation_preview_delete_dialog',
                          logButtonClicks: false,
                          title: AppStrings.deleteCreation,
                          message: AppStrings.dlgDeleteDesc,
                          confirmText: AppStrings.delete,
                          cancelText: AppStrings.cancel,
                          onConfirm: () {
                            controller.deleteSingle(item.id);
                            Get.back();
                            AppToast.showSuccess(
                              AppStrings.deletedSuccessfully,
                            );
                          },
                          onCancel: () => LogEventManager.logClick(
                            AnalyticsScreen.creationPreview,
                            'delete_cancel',
                          ),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(6.r),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          size: 22.r,
                          color: AppColors.blackColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Full Preview Card ─────────────────────────────────────
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 18.h),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20.r),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item != null && item.type == 'video')
                          (item.path.startsWith('http') ||
                                  File(item.path).existsSync()
                              ? _PreviewVideo(path: item.path)
                              : Container(color: AppColors.reminderCardBg))
                        else if (item != null && item.path.startsWith('http'))
                          InteractiveViewer(
                            minScale: 1,
                            maxScale: 4,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox.expand(
                              child: _PreviewImage(
                                provider: NetworkImage(item.path),
                              ),
                            ),
                          )
                        else if (item != null && File(item.path).existsSync())
                          InteractiveViewer(
                            minScale: 1,
                            maxScale: 4,
                            clipBehavior: Clip.hardEdge,
                            child: SizedBox.expand(
                              child: _PreviewImage(
                                provider: FileImage(File(item.path)),
                              ),
                            ),
                          )
                        else
                          Container(color: AppColors.reminderCardBg),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Save to gallery + Share ───────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 12.h),
                child: Row(
                  children: [
                    if (item != null) ...[
                      Expanded(
                        // Outline text defaults to white (made for dark
                        // backgrounds): pink here so "Save" shows.
                        // Always "Save": it can be saved to the gallery as
                        // many times as the user wants.
                        child: CommonButton.outline(
                          onTap: _saving ? null : _onSaveTap,
                          title: AppStrings.save,
                          isLoading: _saving,
                          fontSize: 15,
                          textColor: AppColors.primaryPink,
                          borderColor: AppColors.primaryPink,
                        ),
                      ),
                      SizedBox(width: 12.w),
                    ],
                    Expanded(
                      child: CommonButton.primary(
                        onTap: () {
                          // The file is required: shareCreation sends it with
                          // its feature message + link, or "file not found".
                          if (item != null) {
                            controller.shareCreation(item);
                          } else {
                            // Same event shareCreation logs above.
                            LogEventManager.logEvent('creation_share_click');
                            AppToast.showError(AppStrings.fileNotFound);
                          }
                        },
                        title: AppStrings.share,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 0.h),
                child: const DynamicAdWidget(
                  adLabel: ADLabelKey.creationDetailBottomAd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Plays a saved (or remote) video on the detail screen: loops, starts
/// automatically, tap to pause / play. Pink spinner while it loads.
class _PreviewVideo extends StatefulWidget {
  final String path;

  const _PreviewVideo({required this.path});

  @override
  State<_PreviewVideo> createState() => _PreviewVideoState();
}

class _PreviewVideoState extends State<_PreviewVideo> {
  late final VideoPlayerController _video;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _video = widget.path.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(widget.path))
        : VideoPlayerController.file(File(widget.path));
    _video
      ..setLooping(true)
      ..initialize()
          .then((_) {
            if (!mounted) return;
            setState(() {});
            _video.play();
          })
          .catchError((_) {
            if (mounted) setState(() => _failed = true);
          });
    // Redraw the play icon when playback state changes.
    _video.addListener(_onVideoChanged);
  }

  bool _wasPlaying = false;

  void _onVideoChanged() {
    final playing = _video.value.isPlaying;
    if (playing != _wasPlaying && mounted) {
      _wasPlaying = playing;
      setState(() {});
    }
  }

  @override
  void dispose() {
    _video.removeListener(_onVideoChanged);
    _video.dispose();
    super.dispose();
  }

  void _togglePlay() {
    if (!_video.value.isInitialized) return;
    _video.value.isPlaying ? _video.pause() : _video.play();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || _video.value.hasError) {
      return Container(
        color: AppColors.reminderCardBg,
        alignment: Alignment.center,
        child: Icon(
          Icons.videocam_off_outlined,
          size: 36.r,
          color: AppColors.blackColor.withValues(alpha: 0.3),
        ),
      );
    }
    if (!_video.value.isInitialized) {
      return Container(
        color: AppColors.reminderCardBg,
        alignment: Alignment.center,
        child: SizedBox(
          width: 26.r,
          height: 26.r,
          child: const CircularProgressIndicator(
            color: AppColors.primaryPink,
            strokeWidth: 2.4,
          ),
        ),
      );
    }
    final size = _video.value.size;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_video.value.isInitialized) {
          LogEventManager.logClick(
            AnalyticsScreen.creationPreview,
            'video_toggle',
            {'action': _video.value.isPlaying ? 'pause' : 'play'},
          );
        }
        _togglePlay();
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: AppColors.blackColor,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: VideoPlayer(_video),
              ),
            ),
          ),
          if (!_video.value.isPlaying)
            Center(
              child: Container(
                width: 60.r,
                height: 60.r,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 38.r,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Full photo for the detail screen. Large saved photos take a moment to
/// decode; instead of a blank white box it shows a soft pink placeholder
/// with a spinner, then fades the photo in.
class _PreviewImage extends StatelessWidget {
  final ImageProvider provider;

  const _PreviewImage({required this.provider});

  Widget _placeholder({bool failed = false}) {
    return Container(
      color: AppColors.reminderCardBg,
      alignment: Alignment.center,
      child: failed
          ? Icon(
              Icons.broken_image_outlined,
              size: 36.r,
              color: AppColors.blackColor.withValues(alpha: 0.3),
            )
          : SizedBox(
              width: 26.r,
              height: 26.r,
              child: const CircularProgressIndicator(
                color: AppColors.primaryPink,
                strokeWidth: 2.4,
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Image(
      image: provider,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        // Already decoded (cached): show at once.
        if (wasSynchronouslyLoaded) return child;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (frame == null) _placeholder(),
            AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 180),
              child: child,
            ),
          ],
        );
      },
      errorBuilder: (context, error, stack) => _placeholder(failed: true),
    );
  }
}
