import 'dart:ui' as ui;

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

  /// True while the preview popup is on screen.
  static bool get isOpen => _isOpen;

  /// True once the open popup's video is really playing (first frame up).
  /// The hold guide's demo waits for it before closing a video preview.
  static bool _videoPlaying = false;
  static bool get isVideoPlaying => _videoPlaying;

  /// Closes the popup if it is open (used by the one-time guide demo).
  static void closeIfOpen() {
    if (_isOpen) Get.back();
  }

  static Future<void> show({
    required TemplateItemModel item,
    required bool isVideo,
    required VoidCallback onGenerate,
    String source = 'templates',
    bool isDemo = false,

    /// Card templates: the design has its own frame/border close to the
    /// edge, so the popup uses much smaller corners to not cut it.
    bool isCard = false,

    /// Button text; defaults to "Generate Photo" / "Generate Video".
    String? generateLabel,

    /// Same tag as a [Hero] around the tile: the tile flies into the popup
    /// and back. Must be unique among the tiles on screen.
    String? heroTag,
  }) async {
    if (_isOpen || item.image.isEmpty) return;
    _isOpen = true;
    _videoPlaying = false;
    HapticFeedback.mediumImpact();
    final params = {
      'template': item.id,
      'type': isVideo ? 'video' : (isCard ? 'card' : 'photo'),
      'source': source,
      'demo': isDemo ? 1 : 0,
    };
    LogEventManager.logEvent('template_preview_open', params);

    // Load the picture first (usually from disk cache) so the popup has its
    // final size on the first frame and the hero lands without a jump.
    final firstImage = isVideo ? item.thumbnail : item.image;
    final ctx = Get.context;
    if (ctx != null && firstImage.startsWith('http')) {
      try {
        await precacheImage(
          CachedNetworkImageProvider(firstImage),
          ctx,
        ).timeout(const Duration(milliseconds: 400));
      } catch (_) {
        // Slow / failed: open anyway, the placeholder shows.
      }
    }

    final navigator = Get.key.currentState;
    if (navigator == null) {
      _isOpen = false;
      return;
    }
    // A see-through page route (not a dialog) so the Hero can fly.
    final result = await navigator.push<String>(
      PageRouteBuilder<String>(
        opaque: false,
        barrierDismissible: false,
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, animation, _) => _PeekDialog(
          item: item,
          isVideo: isVideo,
          isCard: isCard,
          animation: animation,
          heroTag: heroTag,
          generateLabel:
              generateLabel ??
              (isVideo ? 'generateVideo'.tr : 'generatePhoto'.tr),
        ),
      ),
    );
    _isOpen = false;
    _videoPlaying = false;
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
    required this.animation,
    required this.generateLabel,
    this.isCard = false,
    this.heroTag,
  });

  final TemplateItemModel item;
  final bool isVideo;
  final bool isCard;
  final Animation<double> animation;
  final String generateLabel;
  final String? heroTag;

  /// Popup corner radius (before .r): small for cards so their printed
  /// frame is not cut off at the corners.
  double get _radius => isCard ? 6 : 24;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final maxW = size.width - 48.w;
    final maxH = size.height * 0.68;
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);

    Widget media = ClipRRect(
      borderRadius: BorderRadius.circular(_radius.r),
      child: isVideo
          ? _PeekVideo(url: item.image, thumbnailUrl: item.thumbnail)
          : _PeekImage(url: item.image),
    );
    if (heroTag != null) {
      media = Hero(
        tag: heroTag!,
        // While flying: the tile's picture, corners going 16 → popup radius.
        flightShuttleBuilder: (_, anim, _, _, _) {
          final url = isVideo ? item.thumbnail : item.image;
          return AnimatedBuilder(
            animation: anim,
            builder: (context, _) => ClipRRect(
              borderRadius: BorderRadius.circular(
                (16 + (_radius - 16) * anim.value).r,
              ),
              child: url.startsWith('http')
                  ? Image(
                      image: CachedNetworkImageProvider(url),
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    )
                  : const ColoredBox(color: AppColors.captionCardBg),
            ),
          );
        },
        child: media,
      );
    } else {
      // Centre zoom: grows from the middle of the screen, shrinks back
      // into the middle on close.
      media = ScaleTransition(
        scale: Tween(begin: 0.72, end: 1.0).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        ),
        child: FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(0, 0.6, curve: Curves.easeOut),
          ),
          child: media,
        ),
      );
    }

    return Stack(
      children: [
        // Dark + blurred screen behind, growing with the route animation.
        Positioned.fill(
          child: GestureDetector(
            onTap: () => Get.back(),
            child: AnimatedBuilder(
              animation: fade,
              builder: (context, _) => BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: 10 * fade.value,
                  sigmaY: 10 * fade.value,
                ),
                child: ColoredBox(
                  color: AppColors.blackColor.withValues(
                    alpha: 0.45 * fade.value,
                  ),
                ),
              ),
            ),
          ),
        ),
        Center(
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxW, maxHeight: maxH),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(_radius.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.blackColor.withValues(alpha: 0.3),
                          blurRadius: 30.r,
                          offset: Offset(0, 12.h),
                        ),
                      ],
                    ),
                    child: media,
                  ),
                ),
                SizedBox(height: 20.h),
                // Buttons fade / slide in after the picture.
                FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: const Interval(0.45, 1, curve: Curves.easeOut),
                  ),
                  child: SlideTransition(
                    position:
                        Tween(
                          begin: const Offset(0, 0.4),
                          end: Offset.zero,
                        ).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: const Interval(
                              0.45,
                              1,
                              curve: Curves.easeOut,
                            ),
                          ),
                        ),
                    child: SizedBox(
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
                              title: generateLabel,
                              height: 50.h,
                              fontSize: 15,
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

/// Muted looping video for the hold preview.
///
/// Smooth start, no jump:
/// - The thumbnail stays underneath and sets the box size, so the popup
///   never resizes when the video arrives (the buttons don't move).
/// - The video covers that same box and fades in over ~250 ms, only once
///   its first frame is really drawn (no black / empty flash).
/// - Played from the small disk cache when held before; else streamed,
///   and saved to the cache in the background for the next hold.
class _PeekVideo extends StatefulWidget {
  const _PeekVideo({required this.url, required this.thumbnailUrl});

  final String url;
  final String thumbnailUrl;

  @override
  State<_PeekVideo> createState() => _PeekVideoState();
}

class _PeekVideoState extends State<_PeekVideo> {
  VideoPlayerController? _controller;
  bool _showVideo = false;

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
      if (file != null && await file.exists()) {
        c = VideoPlayerController.file(
          File(file.path),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
      } else {
        c = VideoPlayerController.networkUrl(
          uri,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
        // Only videos the user actually previews are kept (small cache).
        AppVideoCache.prefetch([widget.url], limit: 1);
      }
      if (!mounted) {
        unawaited(c.dispose());
        return;
      }
      _controller = c;
      await c.initialize().timeout(const Duration(seconds: 15));
      await c.setLooping(true);
      await c.setVolume(0);
      if (!mounted || _controller != c) return;
      c.addListener(_onFrame);
      await c.play();
      if (mounted) setState(() {});
    } catch (e) {
      if (kDebugMode) debugPrint('TemplatePeekPreview video error: $e');
      // Thumbnail stays.
    }
  }

  /// Fade in only once a real frame is playing.
  void _onFrame() {
    final c = _controller;
    if (c == null || _showVideo) return;
    if (c.value.isPlaying && c.value.position > Duration.zero) {
      c.removeListener(_onFrame);
      TemplatePeekPreview._videoPlaying = true;
      if (mounted) setState(() => _showVideo = true);
    }
  }

  @override
  void dispose() {
    final c = _controller;
    _controller = null;
    c?.removeListener(_onFrame);
    c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    final size = ready ? c.value.size : Size.zero;
    return Stack(
      children: [
        // Sets the popup size (thumbnail ratio) and shows until the video.
        _PeekImage(url: widget.thumbnailUrl),
        if (ready)
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: _showVideo ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              child: FittedBox(
                fit: BoxFit.cover,
                clipBehavior: Clip.hardEdge,
                child: SizedBox(
                  width: size.width > 0 ? size.width : 1,
                  height: size.height > 0 ? size.height : 1,
                  child: VideoPlayer(c),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
