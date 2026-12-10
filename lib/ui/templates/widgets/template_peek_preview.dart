import 'dart:ui' as ui;

import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';

import '../../../data/models/templates_api_model.dart';
import '../../../utils/config_packages.dart';
import '../../../utils/video_cache_manager.dart';

/// Long-press preview of a template: the photo full size, or the video
/// playing, in a popup over a blurred screen. Stays open after the finger
/// is lifted; "Close" shuts it, "Generate" shuts it and runs [onGenerate]
/// (the same flow as tapping the tile).
class TemplatePeekPreview {
  TemplatePeekPreview._();

  static bool _isOpen = false;

  static Future<void> show({
    required TemplateItemModel item,
    required bool isVideo,
    required VoidCallback onGenerate,
    String source = 'templates',
    bool isDemo = false,

    /// Button text; defaults to "Generate Photo" / "Generate Video".
    String? generateLabel,
  }) async {
    if (_isOpen || item.image.isEmpty) return;
    _isOpen = true;
    HapticFeedback.mediumImpact();
    final params = {
      'template': item.id,
      'type': isVideo ? 'video' : 'photo',
      'source': source,
      'demo': isDemo ? 1 : 0,
    };
    LogEventManager.logEvent('template_preview_open', params);
    final result = await Get.dialog<String>(
      _PeekDialog(
        item: item,
        isVideo: isVideo,
        generateLabel:
            generateLabel ??
            (isVideo ? 'generateVideo'.tr : 'generatePhoto'.tr),
      ),
      barrierColor: AppColors.blackColor.withValues(alpha: 0.45),
      useSafeArea: false,
    );
    _isOpen = false;
    if (result == 'generate') {
      LogEventManager.logEvent('template_preview_generate_click', params);
      onGenerate();
    } else {
      // Close button, back, or tap outside.
      LogEventManager.logEvent('template_preview_close_click', params);
    }
  }
}

class _PeekDialog extends StatelessWidget {
  const _PeekDialog({
    required this.item,
    required this.isVideo,
    required this.generateLabel,
  });

  final TemplateItemModel item;
  final bool isVideo;
  final String generateLabel;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final maxW = size.width - 48.w;
    final maxH = size.height * 0.68;

    return Stack(
      children: [
        // Blur everything behind (the popup covers the whole screen).
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Get.back(),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
        ),
        Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.88, end: 1),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: maxW,
                      maxHeight: maxH,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24.r),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.blackColor.withValues(alpha: 0.3),
                            blurRadius: 30.r,
                            offset: Offset(0, 12.h),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24.r),
                        child: isVideo
                            ? _PeekVideo(
                                url: item.image,
                                thumbnailUrl: item.thumbnail,
                              )
                            : _PeekImage(url: item.image),
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                  SizedBox(
                    width: maxW,
                    child: Row(
                      children: [
                        Expanded(
                          child: CommonButton(
                            onTap: () => Get.back(),
                            title: 'close'.tr,
                            height: 50.h,
                            backgroundColor: AppColors.whiteColor,
                            textColor: AppColors.blackColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            borderRadius: 30.r,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: CommonButton.primary(
                            onTap: () => Get.back(result: 'generate'),
                            title: isVideo
                                ? 'generateVideo'.tr
                                : 'generatePhoto'.tr,
                            height: 50.h,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Grey box with the grid tile ratio while the media loads.
class _PeekPlaceholder extends StatelessWidget {
  const _PeekPlaceholder();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.76,
      child: Shimmer.fromColors(
        baseColor: const Color(0xFFE6E6EC),
        highlightColor: const Color(0xFFF7F7FA),
        child: Container(color: AppColors.whiteColor),
      ),
    );
  }
}

/// Full image at its own ratio, as large as the box allows.
class _PeekImage extends StatelessWidget {
  const _PeekImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const _PeekPlaceholder();
    return Image(
      image: CachedNetworkImageProvider(url),
      // No width/height: the image keeps its ratio inside the max box.
      fit: BoxFit.contain,
      frameBuilder: (context, child, frame, sync) =>
          frame == null && !sync ? const _PeekPlaceholder() : child,
      errorBuilder: (_, _, _) => const _PeekPlaceholder(),
    );
  }
}

/// Muted looping video at its own ratio; the thumbnail shows until the
/// first frame is ready.
class _PeekVideo extends StatefulWidget {
  const _PeekVideo({required this.url, required this.thumbnailUrl});

  final String url;
  final String thumbnailUrl;

  @override
  State<_PeekVideo> createState() => _PeekVideoState();
}

class _PeekVideoState extends State<_PeekVideo> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final uri = Uri.tryParse(widget.url);
    if (uri == null || !widget.url.startsWith('http')) return;
    VideoPlayerController? c;
    try {
      final cached = await AppVideoCache.instance.getFileFromCache(widget.url);
      final file = cached?.file;
      c = file != null && await file.exists()
          ? VideoPlayerController.file(
              File(file.path),
              videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
            )
          : VideoPlayerController.networkUrl(
              uri,
              videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
            );
      if (!mounted) {
        unawaited(c.dispose());
        return;
      }
      _controller = c;
      await c.initialize().timeout(const Duration(seconds: 15));
      await c.setLooping(true);
      await c.setVolume(0);
      if (!mounted) return;
      await c.play();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (kDebugMode) debugPrint('TemplatePeekPreview video error: $e');
      // Thumbnail stays.
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (_ready && c != null && c.value.isInitialized) {
      return AspectRatio(
        aspectRatio: c.value.aspectRatio,
        child: VideoPlayer(c),
      );
    }
    return _PeekImage(url: widget.thumbnailUrl);
  }
}

/// First visit to Templates: a hand on the first tile shows "hold to
/// preview", then that template's preview opens by itself. Shown once.
class TemplateHoldDemo {
  TemplateHoldDemo._();

  static const String _prefKey = 'has_seen_template_hold_demo';
  static bool _running = false;

  static bool get shouldShow =>
      !_running && !PrefService.getBool(_prefKey, defaultValue: false);

  static Future<void> show({
    required BuildContext context,
    required GlobalKey tileKey,
    required TemplateItemModel item,
    required bool isVideo,
    required VoidCallback onGenerate,
  }) async {
    if (!shouldShow) return;
    final box = tileKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (box == null || !box.hasSize || overlay == null) return;
    if (Get.isDialogOpen == true || Get.isBottomSheetOpen == true) return;

    _running = true;
    await PrefService.setValue(_prefKey, true);
    LogEventManager.logEvent('template_hold_demo_show');

    final rect = box.localToGlobal(Offset.zero) & box.size;
    final entry = OverlayEntry(builder: (_) => _HoldDemoOverlay(tile: rect));
    overlay.insert(entry);
    await Future.delayed(const Duration(milliseconds: 2200));
    entry.remove();
    _running = false;

    await TemplatePeekPreview.show(
      item: item,
      isVideo: isVideo,
      onGenerate: onGenerate,
      isDemo: true,
    );
  }
}

class _HoldDemoOverlay extends StatelessWidget {
  const _HoldDemoOverlay({required this.tile});

  final Rect tile;

  @override
  Widget build(BuildContext context) {
    final hand = 90.r;
    return Material(
      color: AppColors.blackColor.withValues(alpha: 0.45),
      child: Stack(
        children: [
          // The tile stays bright so the user sees which card to hold.
          Positioned.fromRect(
            rect: tile,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: AppColors.whiteColor, width: 2.r),
              ),
            ),
          ),
          Positioned(
            left: tile.center.dx - hand / 2,
            top: tile.center.dy - hand / 2,
            child: IgnorePointer(
              child: Lottie.asset(
                AppAssets.handTapLottie,
                width: hand,
                height: hand,
              ),
            ),
          ),
          Positioned(
            left: 24.w,
            right: 24.w,
            top: tile.bottom + 16.h,
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: AppColors.whiteColor,
                  borderRadius: BorderRadius.circular(30.r),
                ),
                child: CommonText.text(
                  title: 'holdToPreview'.tr,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  textColor: AppColors.blackColor,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
