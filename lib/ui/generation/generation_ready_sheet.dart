import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../data/models/creation_model.dart';
import '../../localization/tr_args.dart';
import '../../routes/app_routes.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/new_badges.dart';

/// "🎉 3 creations are ready" — results that finished while the app was
/// away (already saved in Creations). Tap one to open it.
class GenerationReadySheet extends StatelessWidget {
  final List<CreationItemModel> items;
  final int failedCount;

  const GenerationReadySheet({
    super.key,
    required this.items,
    required this.failedCount,
  });

  /// How the shown sheet was closed (for `generation_ready_sheet_close`);
  /// unset = swiped down / back button.
  static String? _closedVia;

  /// `photo` / `video` / `card` / `anniversary` for events.
  static String eventType(CreationItemModel item) =>
      item.isAnniversary ? 'anniversary' : item.type;

  static Future<void> show({
    required List<CreationItemModel> items,
    required int failedCount,
  }) async {
    LogEventManager.logEvent('generation_ready_sheet_view', {
      'ready': items.length,
      'failed': failedCount,
    });
    _closedVia = null;
    // A tap outside does not close it (buttons / swipe down only).
    await Get.bottomSheet(
      GenerationReadySheet(items: items, failedCount: failedCount),
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: AppColors.transparentColor,
      barrierColor: AppColors.blackColor.withValues(alpha: 0.35),
    );
    LogEventManager.logEvent('generation_ready_sheet_close', {
      'via': _closedVia ?? 'swipe_or_back',
      'ready': items.length,
      'failed': failedCount,
    });
  }

  /// Bigger when there are fewer.
  double get _tileWidth =>
      items.length == 1 ? 160.w : (items.length == 2 ? 135.w : 110.w);

  void _open(CreationItemModel item) {
    LogEventManager.logEvent('generation_ready_sheet_item', {
      'type': eventType(item),
    });
    _closedVia = 'item';
    Get.back();
    Get.toNamed(AppRoutes.creationPreview, arguments: item);
  }

  void _openCreations() {
    LogEventManager.logEvent('generation_ready_sheet_view_all');
    _closedVia = 'view_all';
    Get.back();
    if (Get.currentRoute != AppRoutes.creation) {
      Get.toNamed(AppRoutes.creation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = items.isEmpty
        ? 'notifFailedTitle'.tr
        : (items.length == 1
              ? 'creationReadyOne'.tr
              : 'creationsReadyTitle'.trFill({'count': '${items.length}'}));
    final maxHeight = MediaQuery.of(context).size.height * 0.8;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 14.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.blackColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              CommonText.text(
                title: title,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                textColor: AppColors.blackColor,
                textAlign: TextAlign.center,
              ),
              if (items.isNotEmpty) ...[
                SizedBox(height: 4.h),
                CommonText.text(
                  title: 'creationsReadySubtitle'.tr,
                  fontSize: 13,
                  textColor: AppColors.blackColor.withValues(alpha: 0.6),
                  textAlign: TextAlign.center,
                ),
              ],
              if (failedCount > 0) ...[
                SizedBox(height: 8.h),
                CommonText.text(
                  title: 'creationsFailedLine'.trFill({
                    'count': '$failedCount',
                  }),
                  fontSize: 12.5,
                  textColor: AppColors.primaryPink,
                  textAlign: TextAlign.center,
                ),
              ],
              if (items.isNotEmpty) ...[
                SizedBox(height: 16.h),
                // One row, centred; scrolls sideways when they don't fit.
                SizedBox(
                  height: _tileWidth / 0.78,
                  child: Center(
                    child: ListView.separated(
                      shrinkWrap: true,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => SizedBox(width: 10.w),
                      itemBuilder: (_, i) => SizedBox(
                        width: _tileWidth,
                        child: _ReadyTile(
                          item: items[i],
                          onTap: () => _open(items[i]),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              SizedBox(height: 16.h),
              CommonButton.primary(
                onTap: items.isEmpty
                    ? () {
                        _closedVia = 'got_it';
                        Get.back();
                      }
                    : _openCreations,
                title: items.isEmpty ? 'gotIt'.tr : 'viewInCreations'.tr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadyTile extends StatelessWidget {
  final CreationItemModel item;
  final VoidCallback onTap;

  const _ReadyTile({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final exists = File(item.path).existsSync();
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!exists)
              Container(color: AppColors.reminderCardBg)
            else if (item.type == 'video')
              _VideoFirstFrame(path: item.path)
            else
              Image.file(
                File(item.path),
                fit: BoxFit.cover,
                cacheWidth: 360,
                errorBuilder: (_, _, _) =>
                    Container(color: AppColors.reminderCardBg),
              ),
            if (item.type == 'video')
              Center(
                child: Container(
                  width: 30.r,
                  height: 30.r,
                  decoration: BoxDecoration(
                    color: AppColors.blackColor.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 20.r,
                    color: AppColors.whiteColor,
                  ),
                ),
              ),
            Positioned(top: 6.r, left: 6.r, child: const NewBadge()),
          ],
        ),
      ),
    );
  }
}

class _VideoFirstFrame extends StatefulWidget {
  final String path;

  const _VideoFirstFrame({required this.path});

  @override
  State<_VideoFirstFrame> createState() => _VideoFirstFrameState();
}

class _VideoFirstFrameState extends State<_VideoFirstFrame> {
  late final VideoPlayerController _video;

  @override
  void initState() {
    super.initState();
    _video = VideoPlayerController.file(File(widget.path));
    _video
        .initialize()
        .then((_) {
          if (!mounted) return;
          _video.setVolume(0);
          setState(() {});
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_video.value.isInitialized || _video.value.hasError) {
      return Container(color: AppColors.reminderCardBg);
    }
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: _video.value.size.width,
        height: _video.value.size.height,
        child: VideoPlayer(_video),
      ),
    );
  }
}
