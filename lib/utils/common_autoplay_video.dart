import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:video_player/video_player.dart';

import 'app_route_observer.dart';
import 'config_packages.dart';
import 'video_cache_manager.dart';
import 'video_frame_cache.dart';

/// Reusable muted, looping, auto-playing video widget.
/// Plays from disk cache when available so category revisits stay fast.
/// Shows a cached last frame (not shimmer) while re-initializing on revisit.
///
/// Also pauses when another route covers this one (e.g. Home → Paywall) and
/// resumes when that route is popped — same idea as [TickerMode] offstage.
class CommonAutoPlayVideo extends StatefulWidget {
  final String videoUrl;
  final bool enableTapToToggle;

  const CommonAutoPlayVideo({
    super.key,
    required this.videoUrl,
    this.enableTapToToggle = false,
  });

  @override
  State<CommonAutoPlayVideo> createState() => _CommonAutoPlayVideoState();
}

class _CommonAutoPlayVideoState extends State<CommonAutoPlayVideo>
    with RouteAware {
  final GlobalKey _repaintKey = GlobalKey();
  VideoPlayerController? _controller;
  bool _hasError = false;
  int _initToken = 0;
  Uint8List? _placeholderFrame;
  Timer? _frameCaptureTimer;
  bool _capturingFrame = false;
  ModalRoute<void>? _subscribedRoute;
  bool _routeVisible = true;

  @override
  void initState() {
    super.initState();
    _placeholderFrame = AppVideoFrameCache.get(widget.videoUrl);
    _initController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void> && !identical(route, _subscribedRoute)) {
      if (_subscribedRoute != null) {
        AppRouteObserver.instance.unsubscribe(this);
      }
      AppRouteObserver.instance.subscribe(this, route);
      _subscribedRoute = route;
      _routeVisible = route.isCurrent;
    }
    _syncPlayback();
  }

  @override
  void didPushNext() {
    _routeVisible = false;
    _syncPlayback();
  }

  @override
  void didPopNext() {
    _routeVisible = true;
    _syncPlayback();
  }

  void _syncPlayback() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (!mounted) return;

    final shouldPlay =
        _routeVisible && TickerMode.valuesOf(context).enabled;
    if (shouldPlay) {
      if (!controller.value.isPlaying) {
        controller.play();
      }
      _startFrameCaptureTimer();
    } else {
      if (controller.value.isPlaying) {
        controller.pause();
      }
      _stopFrameCaptureTimer();
      unawaited(_captureCurrentFrame());
    }
  }

  @override
  void didUpdateWidget(covariant CommonAutoPlayVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _stopFrameCaptureTimer();
      _disposeController();
      _hasError = false;
      _placeholderFrame = AppVideoFrameCache.get(widget.videoUrl);
      _initController();
    }
  }

  void _startFrameCaptureTimer() {
    if (_frameCaptureTimer != null) return;
    _frameCaptureTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_captureCurrentFrame());
    });
  }

  void _stopFrameCaptureTimer() {
    _frameCaptureTimer?.cancel();
    _frameCaptureTimer = null;
  }

  Future<void> _captureCurrentFrame() async {
    if (_capturingFrame) return;
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (!mounted) return;

    _capturingFrame = true;
    try {
      await Future<void>.delayed(Duration.zero);
      if (!mounted) return;
      final boundary =
          _repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null || !boundary.hasSize) return;

      final image = await boundary.toImage(pixelRatio: 1.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) return;

      final bytes = byteData.buffer.asUint8List();
      AppVideoFrameCache.put(widget.videoUrl, bytes);
      _placeholderFrame = bytes;
    } catch (_) {
      // Capture is best-effort; never break playback.
    } finally {
      _capturingFrame = false;
    }
  }

  Future<void> _initController() async {
    final token = ++_initToken;
    final url = widget.videoUrl;
    final uri = Uri.tryParse(url);
    if (uri == null || url.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    VideoPlayerController? controller;
    try {
      File? cachedFile;
      try {
        cachedFile = await AppVideoCache.getFile(url);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('CommonAutoPlayVideo cache miss/fallback: $e');
        }
      }

      if (!mounted || token != _initToken) return;

      if (cachedFile != null && await cachedFile.exists()) {
        controller = VideoPlayerController.file(
          cachedFile,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
      } else {
        controller = VideoPlayerController.networkUrl(
          uri,
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
      }

      _controller = controller;
      await controller.initialize();
      if (!mounted || token != _initToken || _controller != controller) {
        await controller.dispose();
        return;
      }

      await controller.setLooping(true);
      await controller.setVolume(0.0);
      if (!mounted || token != _initToken || _controller != controller) {
        await controller.dispose();
        return;
      }
      if (mounted && token == _initToken) {
        _syncPlayback();
        setState(() {});
        // Cache first painted frame shortly after play starts.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future<void>.delayed(const Duration(milliseconds: 120), () {
            unawaited(_captureCurrentFrame());
          });
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('CommonAutoPlayVideo error: $e');
      }
      if (controller != null && _controller == controller) {
        _controller = null;
        Future.delayed(const Duration(milliseconds: 50), () {
          controller?.dispose();
        });
      }
      if (mounted && token == _initToken) {
        setState(() => _hasError = true);
      }
    }
  }

  void _disposeController() {
    _initToken++;
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      controller.pause();
      Future.delayed(const Duration(milliseconds: 50), () {
        controller.dispose();
      });
    }
  }

  @override
  void dispose() {
    if (_subscribedRoute != null) {
      AppRouteObserver.instance.unsubscribe(this);
      _subscribedRoute = null;
    }
    _stopFrameCaptureTimer();
    // Persist whatever frame we already hold (last successful capture).
    final frame = _placeholderFrame;
    if (frame != null && frame.isNotEmpty) {
      AppVideoFrameCache.put(widget.videoUrl, frame);
    }
    _disposeController();
    super.dispose();
  }

  Widget _buildPlaceholder() {
    final frame = _placeholderFrame ?? AppVideoFrameCache.get(widget.videoUrl);
    if (frame != null && frame.isNotEmpty) {
      return Image.memory(
        frame,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.low,
      );
    }
    return Shimmer.fromColors(
      baseColor: const Color(0xFFD6D6E0),
      highlightColor: const Color(0xFFF5F5FA),
      child: Container(color: AppColors.whiteColor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_hasError) {
      // Prefer last frame over error icon if we have one.
      final frame = _placeholderFrame ?? AppVideoFrameCache.get(widget.videoUrl);
      if (frame != null && frame.isNotEmpty) {
        return Image.memory(
          frame,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        );
      }
      return Container(
        color: AppColors.captionCardBg,
        child: Center(
          child: Icon(
            Icons.videocam_off_outlined,
            size: 28.r,
            color: AppColors.blackColor.withValues(alpha: 0.2),
          ),
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return _buildPlaceholder();
    }

    final size = controller.value.size;
    final videoWidget = RepaintBoundary(
      key: _repaintKey,
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: size.width > 0 ? size.width : 1,
          height: size.height > 0 ? size.height : 1,
          child: VideoPlayer(controller),
        ),
      ),
    );

    if (!widget.enableTapToToggle) return videoWidget;

    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final isPlaying = value.isPlaying;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (isPlaying) {
              controller.pause();
            } else {
              controller.play();
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              child!,
              if (!isPlaying)
                Center(
                  child: Container(
                    width: 56.r,
                    height: 56.r,
                    decoration: BoxDecoration(
                      color: AppColors.blackColor.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 34.r,
                      color: AppColors.whiteColor,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      child: videoWidget,
    );
  }
}
