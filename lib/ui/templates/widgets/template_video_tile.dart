import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/app_route_observer.dart';
import '../../../utils/video_cache_manager.dart';
import '../../../utils/video_frame_cache.dart';

/// Video template tile of the Templates grid.
///
/// - The backend thumbnail shows at once (disk-cached image, so a category
///   seen before never shows a shimmer, even after an app restart).
/// - A video player is made only while the tile is on screen ([active]),
///   after it has stayed there a moment (no players while flinging), one
///   at a time across the app (no decoder spike). It fades in over the
///   thumbnail once its first frame is up.
/// - Off screen (or another tab / category / route on top): the player is
///   disposed and the thumbnail stays — nothing to see changes.
class TemplateVideoTile extends StatefulWidget {
  const TemplateVideoTile({
    super.key,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.active,
  });

  final String videoUrl;
  final String thumbnailUrl;

  /// True while the tile is on screen in the shown category.
  final bool active;

  @override
  State<TemplateVideoTile> createState() => _TemplateVideoTileState();
}

class _TemplateVideoTileState extends State<TemplateVideoTile> with RouteAware {
  /// Players are created one after another (initialize() is heavy).
  static Future<void> _initChain = Future<void>.value();

  /// Wait on screen before making a player (skips tiles flung past).
  static const Duration _settleDelay = Duration(milliseconds: 220);

  VideoPlayerController? _controller;
  final GlobalKey _videoKey = GlobalKey();
  bool _showVideo = false;
  bool _failed = false;
  int _token = 0;
  Timer? _settleTimer;
  ModalRoute<void>? _route;
  bool _routeVisible = true;

  bool get _shouldPlay =>
      widget.active &&
      _routeVisible &&
      !_failed &&
      mounted &&
      TickerMode.valuesOf(context).enabled;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<void> && !identical(route, _route)) {
      if (_route != null) AppRouteObserver.instance.unsubscribe(this);
      AppRouteObserver.instance.subscribe(this, route);
      _route = route;
      _routeVisible = route.isCurrent;
    }
    _sync();
  }

  @override
  void didUpdateWidget(covariant TemplateVideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _failed = false;
      _release();
    }
    _sync();
  }

  @override
  void didPushNext() {
    _routeVisible = false;
    _sync();
  }

  @override
  void didPopNext() {
    _routeVisible = true;
    _sync();
  }

  void _sync() {
    if (_shouldPlay) {
      final c = _controller;
      if (c != null) {
        if (c.value.isInitialized && !c.value.isPlaying) c.play();
        return;
      }
      if (_settleTimer != null) return;
      _settleTimer = Timer(_settleDelay, () {
        _settleTimer = null;
        if (_shouldPlay && _controller == null) _start();
      });
    } else {
      _release();
    }
  }

  void _start() {
    final token = ++_token;
    _initChain = _initChain.then((_) => _create(token)).catchError((_) {});
  }

  Future<void> _create(int token) async {
    if (!mounted || token != _token || !_shouldPlay) return;
    final url = widget.videoUrl;
    final uri = Uri.tryParse(url);
    if (uri == null || !url.startsWith('http')) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    VideoPlayerController? c;
    try {
      // Disk copy when there is one; else stream (and cache for next time).
      final cached = await AppVideoCache.instance.getFileFromCache(url);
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
        AppVideoCache.prefetch([url], limit: 1);
      }
      if (!mounted || token != _token) {
        unawaited(c.dispose());
        return;
      }
      _controller = c;
      // A stuck load must not hold up the other tiles (one-at-a-time chain).
      await c.initialize().timeout(const Duration(seconds: 12));
      await c.setLooping(true);
      await c.setVolume(0);
      if (!mounted || token != _token || _controller != c) {
        unawaited(c.dispose());
        return;
      }
      c.addListener(_onFrame);
      if (_shouldPlay) await c.play();
      if (mounted) setState(() {});
    } catch (e) {
      if (kDebugMode) debugPrint('TemplateVideoTile error: $e');
      if (c != null && _controller == c) _controller = null;
      unawaited(c?.dispose());
      // Thumbnail stays; no retry loop.
      if (mounted && token == _token) setState(() => _failed = true);
    }
  }

  /// Fade the video in only once it really shows a frame.
  void _onFrame() {
    final c = _controller;
    if (c == null || _showVideo) return;
    if (c.value.isPlaying && c.value.position > Duration.zero) {
      c.removeListener(_onFrame);
      if (mounted) setState(() => _showVideo = true);
      // No backend thumbnail: keep one frame in memory, so coming back to
      // this category shows it instead of a shimmer.
      if (!widget.thumbnailUrl.startsWith('http') &&
          !AppVideoFrameCache.contains(widget.videoUrl)) {
        Future.delayed(const Duration(milliseconds: 400), _captureFrame);
      }
    }
  }

  Future<void> _captureFrame() async {
    if (!mounted || !_showVideo) return;
    try {
      final boundary =
          _videoKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null || !boundary.hasSize) return;
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) return;
      AppVideoFrameCache.put(widget.videoUrl, data.buffer.asUint8List());
    } catch (_) {
      // Best effort only.
    }
  }

  void _release({bool rebuild = true}) {
    _settleTimer?.cancel();
    _settleTimer = null;
    _token++;
    final c = _controller;
    _controller = null;
    if (rebuild && _showVideo && mounted) {
      setState(() => _showVideo = false);
    } else {
      _showVideo = false;
    }
    if (c != null) {
      c.removeListener(_onFrame);
      c.pause();
      Future.delayed(const Duration(milliseconds: 50), c.dispose);
    }
  }

  @override
  void dispose() {
    if (_route != null) AppRouteObserver.instance.unsubscribe(this);
    _release(rebuild: false);
    super.dispose();
  }

  Widget _thumbnail() {
    final placeholder = Shimmer.fromColors(
      baseColor: const Color(0xFFE6E6EC),
      highlightColor: const Color(0xFFF7F7FA),
      child: Container(color: AppColors.whiteColor),
    );
    final frame = AppVideoFrameCache.get(widget.videoUrl);
    final Widget fallback = frame != null
        ? Image.memory(frame, fit: BoxFit.cover, gaplessPlayback: true)
        : placeholder;
    if (!widget.thumbnailUrl.startsWith('http')) {
      if (frame != null) return fallback;
      return _failed
          ? Container(
              color: AppColors.captionCardBg,
              child: Icon(
                Icons.videocam_off_outlined,
                size: 28.r,
                color: AppColors.blackColor.withValues(alpha: 0.2),
              ),
            )
          : placeholder;
    }
    return CachedNetworkImage(
      imageUrl: widget.thumbnailUrl,
      fit: BoxFit.cover,
      memCacheWidth: 400,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => fallback,
      errorWidget: (_, _, _) =>
          frame != null ? fallback : Container(color: AppColors.captionCardBg),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    final size = ready ? c.value.size : Size.zero;
    return Stack(
      fit: StackFit.expand,
      children: [
        _thumbnail(),
        if (ready)
          AnimatedOpacity(
            opacity: _showVideo ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: RepaintBoundary(
              key: _videoKey,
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
