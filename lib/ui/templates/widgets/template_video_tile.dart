import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/video_frame_cache.dart';

/// Video template tile of the Templates grid.
///
/// Shows only the backend thumbnail (disk-cached) with a small video icon
/// in the top-right corner. No video player runs in the grid — the video
/// plays only in the hold preview popup (TemplatePeekPreview). Keeps
/// scrolling smooth: no decoders, no network streams while browsing.
class TemplateVideoTile extends StatelessWidget {
  const TemplateVideoTile({
    super.key,
    required this.videoUrl,
    required this.thumbnailUrl,
  });

  final String videoUrl;
  final String thumbnailUrl;

  Widget _noThumbnail() => Container(
    color: AppColors.captionCardBg,
    child: Icon(
      Icons.videocam_outlined,
      size: 28.r,
      color: AppColors.blackColor.withValues(alpha: 0.2),
    ),
  );

  Widget _thumbnail() {
    // A frame kept from an earlier session of the app (older versions
    // played videos in the grid), for videos without a backend thumbnail.
    final frame = AppVideoFrameCache.get(videoUrl);
    final Widget fallback = frame != null
        ? Image.memory(frame, fit: BoxFit.cover, gaplessPlayback: true)
        : _noThumbnail();
    if (!thumbnailUrl.startsWith('http')) return fallback;
    return CachedNetworkImage(
      imageUrl: thumbnailUrl,
      fit: BoxFit.cover,
      memCacheWidth: 400,
      fadeInDuration: const Duration(milliseconds: 120),
      fadeOutDuration: Duration.zero,
      placeholder: (_, _) => frame != null
          ? fallback
          : Shimmer.fromColors(
              baseColor: const Color(0xFFE6E6EC),
              highlightColor: const Color(0xFFF7F7FA),
              child: Container(color: AppColors.whiteColor),
            ),
      errorWidget: (_, _, _) => fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        _thumbnail(),
        // "This is a video" mark (the tag badge sits top-left).
        Positioned(
          top: 8.h,
          right: 8.w,
          child: Container(
            width: 26.r,
            height: 26.r,
            decoration: BoxDecoration(
              color: AppColors.blackColor.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              size: 18.r,
              color: AppColors.whiteColor,
            ),
          ),
        ),
      ],
    );
  }
}
