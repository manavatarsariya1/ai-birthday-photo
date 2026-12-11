import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../constant/app_strings.dart';
import '../../controllers/templates/templates_controller.dart';
import '../../data/models/templates_api_model.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_shimmer_box.dart';
import '../../utils/common_text.dart';
import 'widgets/template_hold_guide.dart';
import 'widgets/template_peek_preview.dart';
import 'widgets/template_press_scale.dart';
import 'widgets/template_tag_badge.dart';
import 'widgets/template_video_tile.dart';

class TemplatesScreen extends StatefulWidget {
  const TemplatesScreen({super.key});

  @override
  State<TemplatesScreen> createState() => _TemplatesScreenState();
}

class _TemplatesScreenState extends State<TemplatesScreen>
    with ScreenAnalyticsMixin<TemplatesScreen> {
  late final controller = Get.put(TemplatesController());

  @override
  String get analyticsScreenName => AnalyticsScreen.templates;

  Widget _headerTitles() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommonText.text(
          title: AppStrings.exploreTemplates,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          textColor: AppColors.blackColor,
        ),
        SizedBox(height: 2.h),
        CommonText.text(
          title: AppStrings.exploreTemplatesSubtitle,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          textColor: AppColors.blackColor.withValues(alpha: 0.55),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 12.h),

          // ── Header ────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _headerTitles()),
                SizedBox(width: 8.w),
                // Replays the "press & hold to preview" guide.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: TemplateHoldGuide.requestReplay,
                  child: Container(
                    width: 32.r,
                    height: 32.r,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE3F9),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryPink.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Icon(
                      Icons.question_mark_rounded,
                      size: 17.r,
                      color: AppColors.primaryPink,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          // ── Segmented Tab: Photo | Video | Card (Sliding Pill) ──
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Container(
              height: 42.h,
              padding: EdgeInsets.all(4.r),
              decoration: BoxDecoration(
                color: AppColors.backgroundColor,
                borderRadius: BorderRadius.circular(30.r),
              ),
              child: Obx(() {
                final selected = controller.selectedTypeIndex.value;
                return Stack(
                  children: [
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeInOut,
                      alignment: Alignment(-1.0 + (selected * 1.0), 0.0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / controller.types.length,
                        heightFactor: 1.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor,
                            borderRadius: BorderRadius.circular(26.r),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.blackColor.withValues(
                                  alpha: 0.06,
                                ),
                                blurRadius: 6.r,
                                offset: Offset(0, 2.h),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(controller.types.length, (index) {
                        final isActive = selected == index;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                controller.onTypeChanged(index, fromTap: true),
                            behavior: HitTestBehavior.opaque,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: CommonText.text(
                                  title: controller.types[index],
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  maxLines: 1,
                                  textColor: isActive
                                      ? AppColors.blackColor
                                      : AppColors.blackColor.withValues(
                                          alpha: 0.55,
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
              }),
            ),
          ),

          SizedBox(height: 12.h),

          // ── Category Filter Chips ─────────────────────────────
          SizedBox(
            height: 36.h,
            child: Obx(() {
              final cats = controller.categories;
              if (controller.isLoading.value && cats.isEmpty) {
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 4,
                  separatorBuilder: (_, _) => SizedBox(width: 8.w),
                  itemBuilder: (_, _) => SizedBox(
                    width: 86.w,
                    child: CommonShimmerBox(borderRadius: 9999.r),
                  ),
                );
              }
              return SingleChildScrollView(
                controller: controller.categoryScrollController,
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                physics: const ClampingScrollPhysics(),
                child: Row(
                  children: List.generate(cats.length, (index) {
                    return Padding(
                      padding: EdgeInsets.only(
                        right: index < cats.length - 1 ? 8.w : 0,
                      ),
                      child: Builder(
                        builder: (pillContext) {
                          return Obx(() {
                            final isActive =
                                controller.selectedCategoryIndex.value == index;
                            if (isActive) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (pillContext.mounted) {
                                  Scrollable.ensureVisible(
                                    pillContext,
                                    alignment: 0.5,
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOut,
                                  );
                                }
                              });
                            }
                            return GestureDetector(
                              onTap: () {
                                controller.onCategoryChanged(index);
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (pillContext.mounted) {
                                    Scrollable.ensureVisible(
                                      pillContext,
                                      alignment: 0.5,
                                      duration: const Duration(
                                        milliseconds: 280,
                                      ),
                                      curve: Curves.easeOut,
                                    );
                                  }
                                });
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 20.w,
                                  vertical: 8.h,
                                ),
                                decoration: BoxDecoration(
                                  gradient: isActive
                                      ? AppColors.primaryGradient
                                      : null,
                                  color: isActive ? null : AppColors.whiteColor,
                                  borderRadius: BorderRadius.circular(9999.r),
                                  border: Border.all(
                                    color: isActive
                                        ? AppColors.transparentColor
                                        : AppColors.borderColor,
                                    width: 1.r,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: CommonText.text(
                                  title: cats[index],
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  textColor: isActive
                                      ? AppColors.whiteColor
                                      : AppColors.blackColor.withValues(
                                          alpha: 0.7,
                                        ),
                                ),
                              ),
                            );
                          });
                        },
                      ),
                    );
                  }),
                ),
              );
            }),
          ),

          SizedBox(height: 14.h),

          // ── 2-Column Templates Grid ───────────────────────────
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                final len = controller.categories.length;
                final curr = controller.selectedCategoryIndex.value;
                if (v < -250 && curr < len - 1) {
                  controller.onCategoryChanged(curr + 1);
                } else if (v > 250 && curr > 0) {
                  controller.onCategoryChanged(curr - 1);
                }
              },
              child: Obx(() {
                final cats = controller.apiCategories;
                final selectedCatIdx = controller.selectedCategoryIndex.value;
                final isLoading =
                    controller.isLoading.value ||
                    controller.isLoadingAssets.value;

                if (cats.isEmpty) {
                  final items = controller.currentTemplates;
                  if (!isLoading && items.isEmpty) {
                    return RefreshIndicator(
                      color: AppColors.primaryPink,
                      onRefresh: () =>
                          controller.fetchTemplates(forceRefresh: true),
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: 0.55.sh,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.photo_library_outlined,
                                  size: 48.r,
                                  color: AppColors.blackColor.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                CommonText.text(
                                  title: 'noTemplatesAvailable'.tr,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  textColor: AppColors.blackColor.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return _CategoryGrid(
                    key: ValueKey(
                      '${controller.selectedTypeIndex.value}_empty',
                    ),
                    controller: controller,
                    items: items,
                    isLoading: isLoading,
                    isCurrent: true,
                    isLoadingMore: controller.isLoadingMore.value,
                  );
                }

                final safeIdx = selectedCatIdx.clamp(0, cats.length - 1);

                return IndexedStack(
                  index: safeIdx,
                  children: List.generate(cats.length, (catIdx) {
                    final cat = cats[catIdx];
                    final isCurrent = catIdx == safeIdx;
                    final isVisited =
                        isCurrent ||
                        controller.visitedCategoryIds.contains(cat.id);
                    if (!isVisited) {
                      return const SizedBox.shrink();
                    }
                    final items = isCurrent
                        ? controller.currentTemplates
                        : controller.templatesForCategory(catIdx);
                    final catLoading = isCurrent && isLoading;

                    if (!catLoading && items.isEmpty) {
                      return RefreshIndicator(
                        color: AppColors.primaryPink,
                        onRefresh: () =>
                            controller.fetchTemplates(forceRefresh: true),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: SizedBox(
                            height: 0.55.sh,
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.photo_library_outlined,
                                    size: 48.r,
                                    color: AppColors.blackColor.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                  SizedBox(height: 10.h),
                                  CommonText.text(
                                    title: 'noTemplatesAvailable'.tr,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    textColor: AppColors.blackColor.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    return _CategoryGrid(
                      key: ValueKey(
                        '${controller.selectedTypeIndex.value}_${cat.id}',
                      ),
                      controller: controller,
                      items: items,
                      isLoading: catLoading,
                      isCurrent: isCurrent,
                      isLoadingMore:
                          isCurrent && controller.isLoadingMore.value,
                    );
                  }),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// 2-column grid of one category.
///
/// Video tiles show their thumbnail right away; only the tiles on screen in
/// the shown category get a playing video (worked out from the scroll
/// offset, no per-tile visibility checks). Loads the next page near the end
/// (and when the first page doesn't fill the screen), with shimmer tiles
/// at the bottom while it loads.
class _CategoryGrid extends StatefulWidget {
  const _CategoryGrid({
    super.key,
    required this.controller,
    required this.items,
    required this.isLoading,
    required this.isCurrent,
    required this.isLoadingMore,
  });

  final TemplatesController controller;
  final List<TemplateItemModel> items;
  final bool isLoading;
  final bool isCurrent;
  final bool isLoadingMore;

  @override
  State<_CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<_CategoryGrid> {
  static const double _aspect = 0.76;

  /// First and last index on screen (one row of slack each side).
  final ValueNotifier<(int, int)> _visible = ValueNotifier((0, 7));
  double _rowExtent = 1;
  double _viewport = 0;
  double _offset = 0;

  /// First tile, for the one-time "hold to preview" guide.
  final GlobalKey _firstTileKey = GlobalKey();
  bool _guideScheduled = false;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    TemplateHoldGuide.replayRequest.addListener(_replayGuide);
  }

  /// "?" on the header: scroll to the top and play the guide again.
  Future<void> _replayGuide() async {
    if (!mounted || !widget.isCurrent || widget.isLoading) return;
    if (widget.items.isEmpty || !widget.items.first.image.startsWith('http')) {
      return;
    }
    if (_scroll.hasClients && _scroll.offset > 0) {
      await _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted || !widget.isCurrent) return;
    TemplateHoldGuide.show(
      context: context,
      owner: this,
      tileKey: _firstTileKey,
      force: true,
      onDemoPreview: () => _openPreview(0, isDemo: true),
      onLongPress: () => _openPreview(0),
    );
  }

  @override
  void dispose() {
    // Screen closed before the user touched the template: show it next time.
    TemplateHoldGuide.dismiss(owner: this);
    TemplateHoldGuide.replayRequest.removeListener(_replayGuide);
    _scroll.dispose();
    _visible.dispose();
    super.dispose();
  }

  /// Hold → full preview popup (Close / Generate).
  void _openPreview(int index, {bool isDemo = false}) {
    final items = widget.items;
    if (index >= items.length) return;
    final item = items[index];
    if (!item.image.startsWith('http')) return;
    TemplatePeekPreview.show(
      item: item,
      isVideo: _isVideoUrl(item.image),
      generateLabel: widget.controller.selectedTypeIndex.value == 2
          ? AppStrings.generateCard
          : null,
      isDemo: isDemo,
      onGenerate: () {
        // "Generate" from the guide's demo preview also ends the guide.
        if (isDemo) {
          TemplateHoldGuide.dismiss(completed: true, action: 'generate');
        }
        widget.controller.onTemplateTap(index);
      },
    );
  }

  /// After the templates came from the API: shows the one-time guide on
  /// the first template (Photo, Video or Card tab — only once in total).
  /// The first tile's picture (photo, or video thumbnail) is loaded, with
  /// the same size the tile asks for, so it is really on screen. False if
  /// it failed or took too long.
  Future<bool> _firstTileImageReady() async {
    final item = widget.items.first;
    final isVideo = _isVideoUrl(item.image);
    final url = isVideo ? item.thumbnail : item.image;
    // Video without a backend thumbnail: its first frame shows instead.
    if (!url.startsWith('http')) {
      if (!isVideo) return false;
      await Future.delayed(const Duration(milliseconds: 1500));
      return true;
    }
    final provider = ResizeImage.resizeIfNeeded(
      isVideo ? 400 : 500,
      null,
      CachedNetworkImageProvider(url),
    );
    var ok = true;
    await precacheImage(
      provider,
      context,
      onError: (_, _) => ok = false,
    ).timeout(const Duration(seconds: 12), onTimeout: () => ok = false);
    return ok;
  }

  /// Set when the first picture failed: don't keep retrying on this grid.
  bool _guideImageFailed = false;

  void _maybeShowGuide() {
    if (_guideScheduled ||
        _guideImageFailed ||
        !widget.isCurrent ||
        widget.isLoading ||
        !TemplateHoldGuide.shouldShow ||
        TemplateHoldGuide.isShowing) {
      return;
    }
    final items = widget.items;
    if (items.isEmpty || !items.first.image.startsWith('http')) return;
    if (_offset > 0) return;
    _guideScheduled = true;
    // Start only once the first template's picture is loaded and drawn.
    _firstTileImageReady().then((ok) async {
      if (!mounted) return;
      if (!ok) {
        _guideImageFailed = true;
        _guideScheduled = false;
        return;
      }
      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      final onTop = ModalRoute.of(context)?.isCurrent ?? true;
      final ready =
          widget.isCurrent &&
          !widget.isLoading &&
          widget.items.isNotEmpty &&
          _offset <= 0 &&
          onTop &&
          !(Get.isDialogOpen ?? false) &&
          !(Get.isBottomSheetOpen ?? false);
      final shown =
          ready &&
          TemplateHoldGuide.show(
            context: context,
            owner: this,
            tileKey: _firstTileKey,
            onDemoPreview: () => _openPreview(0, isDemo: true),
            onLongPress: () => _openPreview(0),
          );
      // Not shown now (e.g. a sheet was open): try again on a later frame.
      if (!shown) _guideScheduled = false;
    });
  }

  void _updateVisible() {
    if (_rowExtent <= 0 || _viewport <= 0) return;
    final firstRow = (_offset / _rowExtent).floor() - 1;
    final lastRow = ((_offset + _viewport) / _rowExtent).floor();
    final range = ((firstRow < 0 ? 0 : firstRow) * 2, lastRow * 2 + 1);
    if (range != _visible.value) _visible.value = range;
  }

  void _maybeLoadMore(ScrollMetrics m) {
    if (!widget.isCurrent || widget.isLoadingMore) return;
    if (m.pixels >= m.maxScrollExtent - 300) {
      widget.controller.loadMoreTemplatesForCurrentCategory();
    }
  }

  static bool _isVideoUrl(String url) {
    final p = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    return p.endsWith('.mp4') ||
        p.endsWith('.mov') ||
        p.endsWith('.m4v') ||
        p.endsWith('.webm') ||
        p.endsWith('.mkv') ||
        p.endsWith('.avi');
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final items = widget.items;
    final isVideo = controller.isVideoMode;
    final showShimmer = widget.isLoading && items.isEmpty;
    final extra = widget.isLoadingMore && items.isNotEmpty ? 2 : 0;
    final count = showShimmer ? 6 : items.length + extra;

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - 32.w - 12.w) / 2;
        _rowExtent = tileWidth / _aspect + 12.h;
        _viewport = constraints.maxHeight;
        // Not during build (it rebuilds the tiles).
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _updateVisible();
          _maybeShowGuide();
        });

        return RefreshIndicator(
          color: AppColors.primaryPink,
          onRefresh: () => controller.fetchTemplates(forceRefresh: true),
          child: NotificationListener<ScrollMetricsNotification>(
            // Content size changed (first page / new page): check again.
            onNotification: (n) {
              if (n.depth == 0) _maybeLoadMore(n.metrics);
              return false;
            },
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                if (n.depth != 0) return false;
                _offset = n.metrics.pixels;
                _updateVisible();
                _maybeLoadMore(n.metrics);
                return false;
              },
              child: GridView.builder(
                controller: _scroll,
                scrollCacheExtent: const ScrollCacheExtent.pixels(500),
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                itemCount: count,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 12.h,
                  childAspectRatio: _aspect,
                ),
                itemBuilder: (context, index) {
                  if (showShimmer || index >= items.length) {
                    return const CommonShimmerBox();
                  }
                  final item = items[index];
                  final imageUrl = item.image;
                  final Widget media;
                  if (!imageUrl.startsWith('http')) {
                    media = Container(
                      color: AppColors.captionCardBg,
                      child: Icon(
                        isVideo
                            ? Icons.videocam_outlined
                            : Icons.image_outlined,
                        size: 28.r,
                        color: AppColors.blackColor.withValues(alpha: 0.2),
                      ),
                    );
                  } else if (_isVideoUrl(imageUrl)) {
                    media = ValueListenableBuilder<(int, int)>(
                      valueListenable: _visible,
                      builder: (context, range, _) => TemplateVideoTile(
                        videoUrl: imageUrl,
                        thumbnailUrl: item.thumbnail,
                        active:
                            widget.isCurrent &&
                            index >= range.$1 &&
                            index <= range.$2,
                      ),
                    );
                  } else {
                    media = CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 500,
                      fadeInDuration: Duration.zero,
                      fadeOutDuration: Duration.zero,
                      placeholder: (_, _) => Shimmer.fromColors(
                        baseColor: const Color(0xFFE6E6EC),
                        highlightColor: const Color(0xFFF7F7FA),
                        child: Container(color: AppColors.whiteColor),
                      ),
                      errorWidget: (_, _, _) => Container(
                        color: AppColors.captionCardBg,
                        child: Icon(
                          Icons.image_outlined,
                          size: 28.r,
                          color: AppColors.blackColor.withValues(alpha: 0.2),
                        ),
                      ),
                    );
                  }
                  return GestureDetector(
                    key: index == 0 && widget.isCurrent ? _firstTileKey : null,
                    onTap: () => controller.onTemplateTap(index),
                    onLongPress: imageUrl.startsWith('http')
                        ? () => _openPreview(index)
                        : null,
                    // Shrinks a little while held, so holding feels
                    // like it does something.
                    child: TemplatePressScale(
                      borderRadius: BorderRadius.circular(16.r),
                      forcePressed: index == 0 && widget.isCurrent
                          ? TemplateHoldGuide.tilePressed
                          : null,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16.r),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            media,
                            TemplateTagBadge(tag: item.tagText),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
