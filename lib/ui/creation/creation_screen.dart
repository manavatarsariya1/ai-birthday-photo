import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';

import '../../constant/app_assets.dart';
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
import '../../utils/common_birthday_dialog.dart';
import '../../utils/common_button.dart';
import '../../utils/common_text.dart';
import '../../utils/new_badges.dart';

class CreationScreen extends StatefulWidget {
  const CreationScreen({super.key});

  @override
  State<CreationScreen> createState() => _CreationScreenState();
}

class _CreationScreenState extends State<CreationScreen>
    with ScreenAnalyticsMixin<CreationScreen> {
  late final controller = Get.put(CreationController());

  /// Multi-select "Delete Creation?" dialog and single-item delete sheet.
  static const String _deleteDialog = 'creation_delete_dialog';
  static const String _deleteSheet = 'creation_delete_sheet';

  @override
  String get analyticsScreenName => AnalyticsScreen.creation;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnCreationBack,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── AppBar ────────────────────────────────────────────
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.w,
                      vertical: 10.h,
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            logBackClick();
                            ADService.showBackHomeButtonAd(
                              buttonKey: ADLabelKey.btnCreationBack,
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
                        SizedBox(width: 8.w),
                        CommonText.text(
                          title: AppStrings.creation,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor,
                        ),
                      ],
                    ),
                  ),

                  // ── Segmented Tab (Photo | Video | Card) ──────────────
                  // The white pill follows the finger while swiping.
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    child: _CreationTabBar(controller: controller),
                  ),
                  SizedBox(height: 14.h),

                  // ── Body: swipe Photo ⇄ Video ⇄ Card ──────────────────
                  Expanded(
                    child: PageView(
                      controller: controller.pageController,
                      onPageChanged: controller.onPageChanged,
                      children: List.generate(
                        CreationController.tabs.length,
                        (i) => _CreationTabPage(
                          controller: controller,
                          tabIndex: i,
                          onDeleteTap: (item) =>
                              _showDeleteSheet(controller, item),
                        ),
                      ),
                    ),
                  ),

                  // ── Ad fixed at the bottom (like the language screen) ──
                  // Only while the open tab has creations: an empty tab shows
                  // no ad and requests none. Switching between two tabs that
                  // both have creations keeps the same ad. Hidden (kept
                  // loaded) in multi-select, where the action buttons sit here.
                  Obx(() {
                    final hasItems = controller
                        .groupedFor(controller.selectedTabIndex.value)
                        .isNotEmpty;
                    if (!hasItems) return const SizedBox.shrink();
                    return Offstage(
                      offstage: controller.isSelectionMode.value,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(5.w, 0, 5.w, 3.h),
                        child: const DynamicAdWidget(
                          adLabel: ADLabelKey.creationListMiddleAd,
                        ),
                      ),
                    );
                  }),
                ],
              ),

              // ── Multi-Select Floating Action Buttons ──────────────────
              Obx(() {
                if (!controller.isSelectionMode.value) {
                  return const SizedBox.shrink();
                }
                return Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24.h,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(
                            AnalyticsScreen.creation,
                            'delete_selected',
                            {'count': controller.selectedIds.length},
                          );
                          CommonBirthdayDialog.show(
                            type: BirthdayDialogType.delete,
                            analyticsKey: 'creation_delete_dialog',
                            logButtonClicks: false,
                            title: AppStrings.deleteCreation,
                            message: AppStrings.dlgDeleteDesc,
                            confirmText: AppStrings.delete,
                            cancelText: AppStrings.cancel,
                            onConfirm: controller.deleteSelected,
                            onCancel: () => LogEventManager.logClick(
                              _deleteDialog,
                              'cancel',
                            ),
                          );
                        },
                        child: Container(
                          width: 50.r,
                          height: 50.r,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryPink.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 12.r,
                                offset: Offset(0, 4.h),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.whiteColor,
                            size: 24.r,
                          ),
                        ),
                      ),
                      SizedBox(width: 18.w),
                      GestureDetector(
                        onTap: () {
                          LogEventManager.logClick(
                            AnalyticsScreen.creation,
                            'clear_selection',
                          );
                          controller.clearSelection();
                        },
                        child: Container(
                          width: 50.r,
                          height: 50.r,
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryPink.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 12.r,
                                offset: Offset(0, 4.h),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            color: AppColors.whiteColor,
                            size: 24.r,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showDeleteSheet(
    CreationController controller,
    CreationItemModel item,
  ) async {
    final isVideo = item.type == 'video';
    final isCard = item.type == 'card';
    final deleteTitle = isVideo
        ? AppStrings.deleteVideo
        : isCard
        ? AppStrings.deleteCard
        : AppStrings.deletePhoto;
    final deleteMessage = isVideo
        ? AppStrings.removeThisVideoConfirm
        : isCard
        ? AppStrings.removeThisCardConfirm
        : AppStrings.removeThisImageConfirm;
    await Get.bottomSheet(
      BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.blackColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 14.h),
              Stack(
                alignment: Alignment.center,
                children: [
                  Center(
                    child: CommonText.text(
                      title: deleteTitle,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: GestureDetector(
                      onTap: () {
                        LogEventManager.logClick(_deleteSheet, 'close');
                        Get.back();
                      },
                      child: Container(
                        width: 28.r,
                        height: 28.r,
                        decoration: BoxDecoration(
                          color: AppColors.primaryPink.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close,
                          size: 16.r,
                          color: AppColors.primaryPink,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              CommonText.text(
                title: deleteMessage,
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
                textColor: AppColors.blackColor.withValues(alpha: 0.55),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(16.r),
                child: SizedBox(
                  width: 140.w,
                  height: 170.h,
                  child: _DeletePreview(item: item),
                ),
              ),
              SizedBox(height: 20.h),
              CommonButton.primary(
                onTap: () {
                  Get.back();
                  controller.deleteSingle(item.id);
                },
                title: deleteTitle,
              ),
              SizedBox(height: 10.h),
              GestureDetector(
                onTap: () {
                  LogEventManager.logClick(_deleteSheet, 'cancel');
                  Get.back();
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: 6.h,
                    horizontal: 16.w,
                  ),
                  child: CommonText.text(
                    title: AppStrings.cancel,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    textColor: AppColors.blackColor.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: AppColors.transparentColor,
      barrierColor: AppColors.blackColor.withValues(alpha: 0.25),
    );
  }
}

class _CreationTile extends StatelessWidget {
  final CreationItemModel item;
  final CreationController controller;
  final VoidCallback onDeleteTap;

  const _CreationTile({
    required this.item,
    required this.controller,
    required this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isSelected = controller.selectedIds.contains(item.id);
      final inSelectionMode = controller.isSelectionMode.value;

      return GestureDetector(
        onLongPress: () {
          LogEventManager.logClick(
            AnalyticsScreen.creation,
            'item_long_press',
            {'type': item.type},
          );
          controller.toggleSelection(item.id);
        },
        onTap: () {
          if (inSelectionMode) {
            LogEventManager.logClick(
              AnalyticsScreen.creation,
              'select_toggle',
              {'type': item.type},
            );
            controller.toggleSelection(item.id);
          } else {
            LogEventManager.logClick(AnalyticsScreen.creation, 'item', {
              'type': item.type,
            });
            // Start decoding the full photo now so the detail screen
            // usually shows it at once (no blank flash).
            if (item.type != 'video' &&
                !item.path.startsWith('http') &&
                File(item.path).existsSync()) {
              precacheImage(FileImage(File(item.path)), context);
            }
            Get.toNamed(AppRoutes.creationPreview, arguments: item);
          }
        },
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: isSelected
                ? Border.all(color: AppColors.primaryPink, width: 2.5.r)
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (item.type == 'video' &&
                    (item.path.startsWith('http') ||
                        File(item.path).existsSync()))
                  _VideoThumb(key: ValueKey(item.path), path: item.path)
                else if (item.path.startsWith('http'))
                  Image.network(item.path, fit: BoxFit.cover)
                else if (File(item.path).existsSync())
                  Image.file(File(item.path), fit: BoxFit.cover)
                else
                  Container(color: AppColors.reminderCardBg),

                if (item.isNew && !inSelectionMode)
                  Positioned(top: 8.r, left: 8.r, child: const NewBadge()),

                if (inSelectionMode)
                  Positioned(
                    top: 8.r,
                    right: 8.r,
                    child: Container(
                      width: 24.r,
                      height: 24.r,
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppColors.primaryGradient : null,
                        color: isSelected
                            ? null
                            : AppColors.blackColor.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.whiteColor,
                          width: 1.5.r,
                        ),
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check,
                              size: 14.r,
                              color: AppColors.whiteColor,
                            )
                          : null,
                    ),
                  )
                else
                  Positioned(
                    left: 8.w,
                    bottom: 8.h,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Get.find<CreationController>()
                              .shareCreation(item),
                          child: Container(
                            width: 28.r,
                            height: 28.r,
                            decoration: BoxDecoration(
                              color: AppColors.blackColor.withValues(
                                alpha: 0.55,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.share_outlined,
                              size: 15.r,
                              color: AppColors.whiteColor,
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        GestureDetector(
                          onTap: () {
                            LogEventManager.logClick(
                              AnalyticsScreen.creation,
                              'item_delete',
                              {'type': item.type},
                            );
                            onDeleteTap();
                          },
                          child: Container(
                            width: 28.r,
                            height: 28.r,
                            decoration: BoxDecoration(
                              color: AppColors.blackColor.withValues(
                                alpha: 0.55,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 15.r,
                              color: AppColors.whiteColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

/// Preview inside the delete sheet. Videos show their first frame (like
/// the grid tile); photos and cards reuse the grid's image provider so the
/// already-decoded image appears at once, with a placeholder while loading
/// or if the file can't be read, so the box is never left blank.
class _DeletePreview extends StatelessWidget {
  final CreationItemModel item;

  const _DeletePreview({required this.item});

  Widget _placeholder() => Container(
    color: AppColors.reminderCardBg,
    alignment: Alignment.center,
    child: Icon(
      item.type == 'video' ? Icons.videocam_outlined : Icons.image_outlined,
      size: 32.r,
      color: AppColors.blackColor.withValues(alpha: 0.3),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final isNetwork = item.path.startsWith('http');
    final exists = isNetwork || File(item.path).existsSync();
    if (!exists) return _placeholder();
    if (item.type == 'video') {
      return _VideoThumb(key: ValueKey('delete_${item.path}'), path: item.path);
    }
    final ImageProvider provider = isNetwork
        ? NetworkImage(item.path)
        : FileImage(File(item.path));
    return Image(
      image: provider,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSyncLoaded) {
        if (wasSyncLoaded || frame != null) return child;
        return _placeholder();
      },
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }
}

/// Grid tile for a saved video: its first frame (paused, muted) with a
/// small play badge, so video tiles are never blank.
class _VideoThumb extends StatefulWidget {
  final String path;

  const _VideoThumb({super.key, required this.path});

  @override
  State<_VideoThumb> createState() => _VideoThumbState();
}

class _VideoThumbState extends State<_VideoThumb> {
  late final VideoPlayerController _video;

  @override
  void initState() {
    super.initState();
    _video = widget.path.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(widget.path))
        : VideoPlayerController.file(File(widget.path));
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
    final ready = _video.value.isInitialized && !_video.value.hasError;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (ready)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: _video.value.size.width,
              height: _video.value.size.height,
              child: VideoPlayer(_video),
            ),
          )
        else
          Container(color: AppColors.reminderCardBg),
        Center(
          child: Container(
            width: 34.r,
            height: 34.r,
            decoration: BoxDecoration(
              color: AppColors.blackColor.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              size: 22.r,
              color: AppColors.whiteColor,
            ),
          ),
        ),
      ],
    );
  }
}

/// Photo | Video | Card switcher. Reads the PageView position directly, so
/// the pill and label colours move with the finger, not only on release.
class _CreationTabBar extends StatelessWidget {
  final CreationController controller;

  const _CreationTabBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final count = CreationController.tabs.length;
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: AppColors.primaryPink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9999.r),
      ),
      child: AnimatedBuilder(
        animation: controller.pageController,
        builder: (context, _) {
          final pc = controller.pageController;
          final page = pc.hasClients && pc.position.haveDimensions
              ? (pc.page ?? controller.selectedTabIndex.value.toDouble())
              : controller.selectedTabIndex.value.toDouble();
          return Stack(
            children: [
              // Sliding white pill.
              Positioned.fill(
                child: Align(
                  alignment: AlignmentDirectional(
                    count > 1 ? -1 + 2 * page / (count - 1) : 0,
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / count,
                    heightFactor: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.whiteColor,
                        borderRadius: BorderRadius.circular(9999.r),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.blackColor.withValues(alpha: 0.05),
                            blurRadius: 6.r,
                            offset: Offset(0, 2.h),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: List.generate(count, (i) {
                  // 1 when this tab is fully selected, 0 when a full tab away.
                  final t = (1 - (page - i).abs()).clamp(0.0, 1.0);
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        LogEventManager.logClick(
                          AnalyticsScreen.creation,
                          'tab',
                          {'tab': CreationController.typeForTab(i)},
                        );
                        controller.onTabChanged(i);
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 9.h),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CommonText.text(
                                  title: CreationController.tabs[i],
                                  fontSize: 13,
                                  maxLines: 1,
                                  fontWeight: t > 0.5
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  textColor: Color.lerp(
                                    AppColors.blackColor.withValues(
                                      alpha: 0.55,
                                    ),
                                    AppColors.blackColor,
                                    t,
                                  ),
                                ),
                                // New results not seen in this tab yet.
                                Obx(() {
                                  if (!controller.hasDotFor(i)) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: EdgeInsets.only(left: 5.w),
                                    child: Container(
                                      width: 7.r,
                                      height: 7.r,
                                      decoration: const BoxDecoration(
                                        color: AppColors.primaryPink,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One swipe page: the empty state or the grouped grid for a single type.
class _CreationTabPage extends StatelessWidget {
  final CreationController controller;
  final int tabIndex;
  final ValueChanged<CreationItemModel> onDeleteTap;

  const _CreationTabPage({
    required this.controller,
    required this.tabIndex,
    required this.onDeleteTap,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final grouped = controller.groupedFor(tabIndex);
      if (grouped.isEmpty) {
        return Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      AppAssets.imgNoCreation,
                      width: 170.w,
                      height: 140.h,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(height: 12.h),
                    CommonText.text(
                      title: AppStrings.noCreationYet,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      textColor: AppColors.blackColor.withValues(alpha: 0.65),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      }

      final entries = grouped.entries.toList();
      return ListView.builder(
        // Room for the multi-select buttons; the ad is below the list.
        padding: EdgeInsets.fromLTRB(
          18.w,
          0,
          18.w,
          controller.isSelectionMode.value ? 96.h : 20.h,
        ),
        physics: const ClampingScrollPhysics(),
        itemCount: entries.length,
        itemBuilder: (_, sectionIdx) {
          final entry = entries[sectionIdx];
          final items = entry.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 10.h, top: 6.h),
                child: CommonText.text(
                  title: entry.key,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  textColor: AppColors.blackColor.withValues(alpha: 0.75),
                ),
              ),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 12.h,
                  childAspectRatio: 0.76,
                ),
                itemBuilder: (_, i) {
                  final item = items[i];
                  return _CreationTile(
                    item: item,
                    controller: controller,
                    onDeleteTap: () => onDeleteTap(item),
                  );
                },
              ),
              SizedBox(height: 14.h),
            ],
          );
        },
      );
    });
  }
}
