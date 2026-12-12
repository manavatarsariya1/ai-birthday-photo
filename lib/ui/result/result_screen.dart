import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../constant/app_assets.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/dynamic_ad_widget.dart';
import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../controllers/creation/creation_controller.dart';
import '../../controllers/home/home_controller.dart';
import '../../controllers/settings/settings_controller.dart';
import '../../controllers/templates/templates_controller.dart';
import '../../data/models/templates_api_model.dart';
import '../../utils/common_birthday_dialog.dart';
import '../../routes/app_routes.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/api_service.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_button.dart';
import '../../utils/common_autoplay_video.dart';
import '../../utils/common_text.dart';
import '../../services/rate_us_service.dart';
import '../../utils/share_helper.dart';
import '../../utils/share_texts.dart';
import '../../utils/face_check.dart';
import '../generation/generation_screen.dart';
import 'report_problem_screen.dart';
import 'result_preview_screen.dart';
import 'saved_media_screen.dart';

class ResultScreen extends StatefulWidget {
  final File beforeImage;
  final File? imageFile2;
  final bool isVideo;
  final bool isCard;
  final bool isAnniversary;
  final TemplateItemModel? template;
  final String? resultUrl;
  final String? jobId;

  const ResultScreen({
    super.key,
    required this.beforeImage,
    this.imageFile2,
    this.isVideo = false,
    this.isCard = false,
    this.isAnniversary = false,
    this.template,
    this.resultUrl,
    this.jobId,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin, ScreenAnalyticsMixin<ResultScreen> {
  @override
  String get analyticsScreenName => AnalyticsScreen.result;

  bool _showAfter = true;
  String? _reaction;
  int _reactionRequestId = 0;
  List<Map<String, dynamic>> _moreItems = [];
  bool _isLoadingMore = true;
  bool _isSaving = false;
  bool _isRegenerating = false;

  /// Saving or regenerating: the whole screen is blocked.
  bool get _isBusy => _isSaving || _isRegenerating;

  /// Fades [child] to a whitish look while saving / regenerating, like the
  /// "Generate Card" screen. The button doing the work ([active]) stays
  /// bright so its "Saving..." / "Generating..." loader is clear.
  Widget _dimWhenBusy(Widget child, {bool active = false}) {
    return AnimatedOpacity(
      opacity: _isBusy && !active ? 0.55 : 1,
      duration: const Duration(milliseconds: 200),
      child: child,
    );
  }

  bool _isSharing = false;
  late final AnimationController _panController;

  /// Rate Us already shown on this visit (generation trigger): like / save
  /// don't show it a second time.
  bool _rateUsShownHere = false;

  /// Rate Us after N generations (rate_us_config generation_* keys).
  Future<void> _maybeRateUsForGeneration(String jobId) async {
    final shown = await RateUsService.maybeShowForGeneration(
      jobId: jobId,
      isStillVisible: () {
        if (!mounted) return false;
        // Still here: on top, or only a dialog / sheet over it.
        return (ModalRoute.of(context)?.isCurrent ?? false) ||
            Get.isDialogOpen == true ||
            Get.isBottomSheetOpen == true;
      },
    );
    if (shown) _rateUsShownHere = true;
  }

  /// "Leave Without Saving?" dialog clicks.
  static const String _leaveDialog = 'result_leave_dialog';
  late final Animation<Alignment> _afterAlignmentAnim;

  Future<void> _fetchMoreSubcategories() async {
    try {
      final subId = widget.template?.id ?? '';
      final url = subId.isNotEmpty
          ? '${baseUrl}subcategories/more?subcategoryId=$subId&limit=10'
          : '${baseUrl}subcategories/more?limit=10';
      final response = await ApiService.get(url: url);
      if (!mounted) return;
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == true && decoded['data'] is List) {
          final list = (decoded['data'] as List)
              .map((e) => e as Map<String, dynamic>)
              .where(
                (e) => (e['coverImage']?.toString().trim() ?? '').isNotEmpty,
              )
              .toList();
          setState(() {
            _moreItems = list;
            _isLoadingMore = false;
          });
          return;
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isLoadingMore = false);
    }
  }

  /// Like / dislike. Not locked: the user can switch between them as many
  /// times as they want; each change is sent to the backend.
  Future<void> _submitReaction(String reaction) async {
    // Tapping the one that's already selected does nothing.
    if (_reaction == reaction) return;
    final previous = _reaction;
    final requestId = ++_reactionRequestId;
    setState(() => _reaction = reaction);
    LogEventManager.logEvent('result_${reaction}_click');

    final jobId = widget.jobId ?? '';
    if (jobId.isNotEmpty) {
      final response = await ApiService.post(
        url: '${baseUrl}generations/job/$jobId/reaction',
        body: {'reaction': reaction},
      );
      // A newer tap already replaced this one — let that one report.
      if (requestId != _reactionRequestId) return;
      final ok =
          response != null &&
          (response.statusCode == 200 || response.statusCode == 201);
      if (!ok) {
        // Not saved: put the previous choice back.
        if (mounted) setState(() => _reaction = previous);
        AppToast.showError(AppStrings.somethingWentWrong);
        return;
      }
      // Saved: the highlighted like/dislike icon is the feedback — no toast.
    }

    if (!mounted) return;
    if (reaction == 'like') {
      if (!_rateUsShownHere) await RateUsService.maybeShowForLike();
    } else if (reaction == 'dislike') {
      _openFeedbackFromResult();
    }
  }

  void _openFeedbackFromResult() {
    final controller = Get.isRegistered<SettingsController>()
        ? Get.find<SettingsController>()
        : Get.put(SettingsController());
    controller.openFeedback(fromResult: true);
  }

  @override
  void initState() {
    super.initState();
    // Saved to Creations automatically: seen now, no "New" badge.
    final jobId = widget.jobId ?? '';
    if (jobId.isNotEmpty) {
      CreationController.markSeen(jobId);
      _maybeRateUsForGeneration(jobId);
    }
    _panController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _afterAlignmentAnim = TweenSequence<Alignment>([
      TweenSequenceItem(
        tween: AlignmentTween(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: ConstantTween<Alignment>(Alignment.bottomCenter),
        weight: 10,
      ),
      TweenSequenceItem(
        tween: AlignmentTween(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 45,
      ),
    ]).animate(_panController);

    if (!widget.isVideo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _panController.forward();
      });
    }

    _fetchMoreSubcategories();
  }

  @override
  void dispose() {
    _panController.dispose();
    super.dispose();
  }

  /// Saves the current result. With [openDownload] (Save button) it opens
  /// the Download screen; without it (Save & Continue from the More list)
  /// it only saves and returns whether it worked.
  Future<bool> _saveCurrentCreation({bool openDownload = true}) async {
    if (_isSaving) return false;
    final url = widget.resultUrl ?? '';
    if (url.isEmpty) {
      AppToast.showError('nothingToSave'.tr);
      return false;
    }
    setState(() => _isSaving = true);
    try {
      final mediaType = widget.isVideo
          ? 'video'
          : (widget.isCard ? 'card' : 'photo');
      final savedItem = await CreationController.saveCreationFromUrl(
        url: url,
        type: mediaType,
        id: widget.jobId ?? '',
        isAnniversary: widget.isAnniversary,
      );
      if (!mounted) return savedItem != null;
      if (savedItem != null) {
        final toast = widget.isVideo
            ? AppStrings.videoSavedToGallery
            : (widget.isCard
                  ? AppStrings.cardSavedToGallery
                  : AppStrings.photoSavedToGallery);
        AppToast.showSuccess(toast);
        if (!openDownload) return true;
        if (_rateUsShownHere) {
          // Already asked on this visit: only count the save.
          await RateUsService.countSaveOnly();
        } else {
          await RateUsService.maybeShowForSave();
        }
        if (!mounted) return true;
        // Saved: open the Download screen (its Back / Home go to Home).
        Get.off(() => SavedMediaScreen(item: savedItem));
        return true;
      } else {
        AppToast.showError(
          widget.isVideo
              ? AppStrings.failedToSaveVideo
              : (widget.isCard
                    ? AppStrings.failedToSaveCard
                    : AppStrings.failedToSavePhoto),
        );
        return false;
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ── More list: switch to another template with the same photo ──────────

  /// "Save Before You Go?" dialog clicks.
  static const String _switchDialog = 'result_switch_template_dialog';

  /// Generation type for a More item. The anniversary flow stays
  /// anniversary; otherwise the item's category decides.
  String _moreItemType(Map<String, dynamic> item) {
    if (widget.isAnniversary) return 'anniversary';
    final catName = item['categoryName']?.toString().toLowerCase() ?? '';
    if (catName.contains('video')) return 'video';
    if (catName.contains('card')) return 'card';
    return 'photo';
  }

  /// Old behavior: open the item's category in the Templates tab.
  void _openInTemplates(Map<String, dynamic> item) {
    final type = _moreItemType(item);
    final templatesCtrl = Get.isRegistered<TemplatesController>()
        ? Get.find<TemplatesController>()
        : Get.put(TemplatesController());
    templatesCtrl.selectTypeAndCategory(
      type == 'anniversary' ? 'photo' : type,
      item['id']?.toString() ?? '',
    );
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().selectedTabIndex.value = 1;
    }
    Get.until(
      (route) => route.settings.name == AppRoutes.home || route.isFirst,
    );
  }

  /// Tap on a More item: the current result is not saved yet, so ask first.
  ///   Save & Continue → save this result, then generate the new template.
  ///   Go Anyway       → generate the new template without saving.
  /// Both use the photo(s) already picked and go to the Generation screen.
  /// The dialog stays on screen (spinner on the tapped button, system back
  /// blocked) until the new job has started, then goes straight on.
  void _onMoreItemTap(Map<String, dynamic> item) {
    if (_isBusy) return;
    LogEventManager.logEvent('result_more_item_click');
    final itemId = item['id']?.toString() ?? '';
    CommonBirthdayDialog.show(
      type: BirthdayDialogType.confirm,
      analyticsKey: _switchDialog,
      logButtonClicks: false,
      blockBack: true,
      title: AppStrings.dlgSaveBeforeTitle,
      message: AppStrings.dlgSaveBeforeDesc,
      confirmText: AppStrings.dlgSaveAndContinue,
      cancelText: AppStrings.dlgGoAnyway,
      onConfirm: () {},
      onConfirmAsync: () {
        LogEventManager.logClick(_switchDialog, 'save_and_continue', {
          'item_id': itemId,
        });
        return _prepareMoreItem(item, saveFirst: true);
      },
      onCancelAsync: () {
        LogEventManager.logClick(_switchDialog, 'go_anyway', {
          'item_id': itemId,
        });
        return _prepareMoreItem(item, saveFirst: false);
      },
    );
  }

  /// First template of a More item (the items are template categories).
  Future<TemplateItemModel?> _firstTemplateOf(String categoryId) async {
    if (categoryId.isEmpty) return null;
    try {
      final response = await ApiService.get(
        url: '${baseUrl}subcategories/app/$categoryId/assets?page=1&limit=1',
      );
      if (response == null || response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true || decoded['data'] is! Map) return null;
      final assets =
          (decoded['data'] as Map<String, dynamic>)['assets'] as List? ??
          const [];
      final first = assets.whereType<Map<String, dynamic>>().firstOrNull;
      if (first == null) return null;
      final template = TemplateItemModel.fromJson(first);
      return template.id.isEmpty ? null : template;
    } catch (_) {
      return null;
    }
  }

  /// Runs while the "Save Before You Go?" dialog shows a spinner: saves (if
  /// asked), gets the item's template, shows the `*_regenerate_button`
  /// reward ad (Remote Config) and starts the job. Returns what to do once
  /// the dialog has closed (open Generation / Templates), or null to just
  /// close it (an error toast was already shown).
  Future<VoidCallback?> _prepareMoreItem(
    Map<String, dynamic> item, {
    required bool saveFirst,
  }) async {
    if (saveFirst) {
      final saved = await _saveCurrentCreation(openDownload: false);
      if (!saved || !mounted) return null;
    }

    final template = await _firstTemplateOf(item['id']?.toString() ?? '');
    if (!mounted) return null;
    if (template == null) {
      AppToast.showError(AppStrings.somethingWentWrong);
      return null;
    }
    // The new template needs 2 photos but only 1 was picked: let the user
    // pick photos for it in Templates instead.
    if (template.imageCount > 1 && widget.imageFile2 == null) {
      return () => _openInTemplates(item);
    }
    // The old photo was checked for the OLD template only: check it again
    // for this one (e.g. 2 faces were fine there, not here) before the ad.
    if (!await FaceCheck.validate(template, [
      widget.beforeImage,
      if (template.imageCount > 1) ?widget.imageFile2,
    ])) {
      return null;
    }
    if (!mounted) return null;

    final type = _moreItemType(item);
    final isCard = type == 'card';
    final isVideo = type == 'video';
    // Same reward-ad keys as Regenerate (managed from Remote Config).
    final adLabel = isCard
        ? ADLabelKey.cardRegenerateButton
        : isVideo
        ? ADLabelKey.videoRegenerateButton
        : type == 'anniversary'
        ? ADLabelKey.anniRegenerateButton
        : ADLabelKey.photoRegenerateButton;
    final generationAdLabel = isCard
        ? ADLabelKey.cardGenerationScreen
        : isVideo
        ? ADLabelKey.videoGenerationScreen
        : type == 'anniversary'
        ? ADLabelKey.anniGenerationScreen
        : ADLabelKey.photoGenerationScreen;
    final endpoint = isCard ? 'generations/card' : 'generations/generate';
    final imageField = isCard ? 'image1' : 'image_1';

    // Wait for the ad (or its skip / failure) before starting the job.
    final adDone = Completer<void>();
    ADService.showActionAd(
      adLabel: adLabel,
      onProceed: () {
        if (!adDone.isCompleted) adDone.complete();
      },
    );
    await adDone.future;
    if (!mounted) return null;

    final imageFile2 = template.imageCount > 1 ? widget.imageFile2 : null;
    final result = await GenerationScreen.startGenerationJob(
      imageFile: widget.beforeImage,
      imageFile2: imageFile2,
      template: template,
      customEndpoint: endpoint,
      imageFieldName: imageField,
      generationType: type,
    );
    if (!mounted || result == null) return null;
    return () => Get.off(
      () => GenerationScreen(
        imageFile: widget.beforeImage,
        imageFile2: imageFile2,
        isVideo: isVideo,
        template: template,
        customEndpoint: endpoint,
        imageFieldName: imageField,
        initialJobId: result.jobId,
        initialProgress: result.initialProgress,
        adLabel: generationAdLabel,
      ),
    );
  }

  /// Home button: back to the Home screen on its Home tab. Pops to the
  /// existing Home route; if Home is not in the stack, starts it fresh.
  void _goHome() {
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().selectedTabIndex.value = 0;
    }
    var foundHome = false;
    Get.until((route) {
      if (route.settings.name == AppRoutes.home) foundHome = true;
      return foundHome || route.isFirst;
    });
    if (!foundHome) Get.offAllNamed(AppRoutes.home);
  }

  /// Flow prefix for the back / home button ad keys.
  String get _flowKey => widget.isAnniversary
      ? 'anni'
      : widget.isCard
      ? 'card'
      : widget.isVideo
      ? 'video'
      : 'photo';

  void _handleBack() =>
      _confirmLeaveWithoutSaving(() => Get.back(), source: 'back');

  /// "Leave Without Saving?" — the result on screen is not saved yet (saving
  /// moves to the Download screen). "Keep Editing" just closes the dialog;
  /// "Leave Without Saving" runs [onLeave] (go back, or regenerate).
  void _confirmLeaveWithoutSaving(
    VoidCallback onLeave, {
    required String source,
  }) {
    CommonBirthdayDialog.show(
      type: BirthdayDialogType.confirm,
      analyticsKey: 'result_leave_dialog',
      logButtonClicks: false,
      title: AppStrings.dlgLeaveTitle,
      message: AppStrings.dlgLeaveDesc,
      confirmText: AppStrings.dlgKeepEditing,
      cancelText: AppStrings.dlgLeaveBtn,
      onConfirm: () => LogEventManager.logClick(_leaveDialog, 'keep_editing', {
        'source': source,
      }),
      onCancel: () {
        LogEventManager.logClick(_leaveDialog, 'leave', {'source': source});
        // Regenerate shows its own rewarded ad right after: no second ad.
        if (source == 'regenerate') {
          onLeave();
          return;
        }
        // back_home_button_ad (`<flow>_result_back` / `<flow>_result_home`),
        // then leave.
        ADService.showBackHomeButtonAd(
          buttonKey: ADLabelKey.flowButton(_flowKey, 'result_$source'),
          onProceed: onLeave,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        // Back does nothing while saving / regenerating.
        if (!didPop && !_isBusy) _handleBack();
      },
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: AppColors.whiteColor,
            body: SafeArea(
              child: Column(
                children: [
                  // ── Top Bar: Back | Report & Home ─────────────────
                  _dimWhenBusy(
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () {
                              logBackClick();
                              _handleBack();
                            },
                            child: Padding(
                              padding: EdgeInsets.all(4.r),
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 20.r,
                                color: AppColors.blackColor,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  LogEventManager.logClick(
                                    AnalyticsScreen.result,
                                    'report',
                                  );
                                  Get.to(
                                    () => ReportProblemScreen(
                                      jobId: widget.jobId,
                                    ),
                                  );
                                },
                                child: Padding(
                                  padding: EdgeInsets.all(6.r),
                                  child: SvgPicture.asset(
                                    AppAssets.icReport,
                                    width: 19.r,
                                    height: 19.r,
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              GestureDetector(
                                onTap: () {
                                  if (_isBusy) return;
                                  LogEventManager.logClick(
                                    AnalyticsScreen.result,
                                    'home',
                                  );
                                  // Not saved yet: ask first, like Back.
                                  _confirmLeaveWithoutSaving(
                                    _goHome,
                                    source: 'home',
                                  );
                                },
                                child: Padding(
                                  padding: EdgeInsets.all(6.r),
                                  child: SvgPicture.asset(
                                    AppAssets.icHome,
                                    width: 19.r,
                                    height: 19.r,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          SizedBox(height: 6.h),

                          // ── Title ─────────────────────────────────────────
                          _dimWhenBusy(
                            CommonText.text(
                              // By result type ("Your Card is Ready!"…),
                              // no fixed "Birthday" word.
                              title: widget.isAnniversary
                                  ? AppStrings.yourAnniversaryCreationIsReady
                                  : widget.isCard
                                  ? AppStrings.yourCardIsReady
                                  : widget.isVideo
                                  ? AppStrings.yourVideoIsReady
                                  : AppStrings.yourPhotoIsReady,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              textColor: AppColors.blackColor,
                              textAlign: TextAlign.center,
                            ),
                          ),

                          SizedBox(height: 8.h),

                          // ── Main Result Image Card ────────────────────────
                          _dimWhenBusy(
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18.r),
                                child: SizedBox(
                                  height: 380.h,
                                  width: double.infinity,
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      _showAfter
                                          ? (widget.resultUrl != null &&
                                                    widget.resultUrl!.isNotEmpty
                                                ? ((widget.isVideo ||
                                                          widget.resultUrl!
                                                              .toLowerCase()
                                                              .endsWith('.mp4'))
                                                      ? CommonAutoPlayVideo(
                                                          videoUrl:
                                                              widget.resultUrl!,
                                                          enableTapToToggle:
                                                              true,
                                                        )
                                                      : AnimatedBuilder(
                                                          animation:
                                                              _afterAlignmentAnim,
                                                          builder: (context, _) => CachedNetworkImage(
                                                            imageUrl: widget
                                                                .resultUrl!,
                                                            fit: BoxFit.cover,
                                                            alignment:
                                                                _afterAlignmentAnim
                                                                    .value,
                                                            placeholder: (_, _) => Shimmer.fromColors(
                                                              baseColor:
                                                                  const Color(
                                                                    0xFFD6D6E0,
                                                                  ),
                                                              highlightColor:
                                                                  const Color(
                                                                    0xFFF5F5FA,
                                                                  ),
                                                              child: Container(
                                                                color: AppColors
                                                                    .whiteColor,
                                                              ),
                                                            ),
                                                          ),
                                                        ))
                                                : Image.asset(
                                                    AppAssets.templatesSample,
                                                    fit: BoxFit.cover,
                                                    alignment:
                                                        Alignment.topCenter,
                                                  ))
                                          : (widget.imageFile2 != null
                                                ? Row(
                                                    children: [
                                                      Expanded(
                                                        child: Image.file(
                                                          widget.beforeImage,
                                                          height:
                                                              double.infinity,
                                                          fit: BoxFit.cover,
                                                          alignment: Alignment
                                                              .topCenter,
                                                        ),
                                                      ),
                                                      SizedBox(width: 2.w),
                                                      Expanded(
                                                        child: Image.file(
                                                          widget.imageFile2!,
                                                          height:
                                                              double.infinity,
                                                          fit: BoxFit.cover,
                                                          alignment: Alignment
                                                              .topCenter,
                                                        ),
                                                      ),
                                                    ],
                                                  )
                                                : Image.file(
                                                    widget.beforeImage,
                                                    fit: BoxFit.cover,
                                                    alignment:
                                                        Alignment.topCenter,
                                                  )),

                                      // Top-left: Eye, Like, Dislike
                                      Positioned(
                                        top: 10.h,
                                        left: 10.w,
                                        child: Column(
                                          children: [
                                            _OverlayCircleBtn(
                                              icon: Icons.visibility_outlined,
                                              onTap: () {
                                                LogEventManager.logEvent(
                                                  'result_preview_click',
                                                );
                                                Get.to(
                                                  () => ResultPreviewScreen(
                                                    resultUrl: widget.resultUrl,
                                                    isAnniversary:
                                                        widget.isAnniversary,
                                                    isVideo: widget.isVideo,
                                                    isCard: widget.isCard,
                                                  ),
                                                );
                                              },
                                            ),
                                            SizedBox(height: 8.h),
                                            _OverlayCircleBtn(
                                              icon: _reaction == 'like'
                                                  ? Icons.thumb_up_alt
                                                  : Icons.thumb_up_alt_outlined,
                                              isSelected: _reaction == 'like',
                                              // Never locked: switch anytime.
                                              onTap: () =>
                                                  _submitReaction('like'),
                                            ),
                                            SizedBox(height: 8.h),
                                            _OverlayCircleBtn(
                                              icon: _reaction == 'dislike'
                                                  ? Icons.thumb_down_alt
                                                  : Icons
                                                        .thumb_down_alt_outlined,
                                              isSelected:
                                                  _reaction == 'dislike',
                                              onTap: () =>
                                                  _submitReaction('dislike'),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Bottom-left: Before | After Toggle (Photo only)
                                      if (!widget.isVideo)
                                        Positioned(
                                          left: 10.w,
                                          bottom: 10.h,
                                          child: Container(
                                            padding: EdgeInsets.all(3.r),
                                            decoration: BoxDecoration(
                                              color: AppColors.blackColor
                                                  .withValues(alpha: 0.45),
                                              borderRadius:
                                                  BorderRadius.circular(20.r),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                _ToggleChip(
                                                  title: 'before'.tr,
                                                  isSelected: !_showAfter,
                                                  onTap: () {
                                                    LogEventManager.logClick(
                                                      AnalyticsScreen.result,
                                                      'before_after_toggle',
                                                      {'view': 'before'},
                                                    );
                                                    setState(
                                                      () => _showAfter = false,
                                                    );
                                                  },
                                                ),
                                                _ToggleChip(
                                                  title: 'after'.tr,
                                                  isSelected: _showAfter,
                                                  onTap: () {
                                                    LogEventManager.logClick(
                                                      AnalyticsScreen.result,
                                                      'before_after_toggle',
                                                      {'view': 'after'},
                                                    );
                                                    setState(
                                                      () => _showAfter = true,
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: 14.h),

                          // ── Save Photo / Video CTA ────────────────────────
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                            child: _dimWhenBusy(
                              active: _isSaving,
                              CommonButton.primary(
                                title: widget.isVideo
                                    ? 'saveVideo'.tr
                                    : (widget.isCard
                                          ? 'saveCard'.tr
                                          : 'savePhoto'.tr),
                                isLoading: _isSaving,
                                loadingText: 'saving'.tr,
                                onTap: () {
                                  if (_isSaving || _isRegenerating) return;
                                  LogEventManager.logEvent('result_save_click');
                                  final saveAdLabel = widget.isCard
                                      ? ADLabelKey.cardResultSaveButton
                                      : (widget.isVideo
                                            ? ADLabelKey.videoResultSaveButton
                                            : (widget.isAnniversary ||
                                                      Get.previousRoute
                                                          .contains(
                                                            'Anniversary',
                                                          )
                                                  ? ADLabelKey
                                                        .anniResultSaveButton
                                                  : ADLabelKey
                                                        .photoResultSaveButton));
                                  ADService.showActionAd(
                                    adLabel: saveAdLabel,
                                    onProceed: _saveCurrentCreation,
                                  );
                                },
                              ),
                            ),
                          ),

                          SizedBox(height: 10.h),

                          // ── Regenerate & Share Row ────────────────────────
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _dimWhenBusy(
                                    active: _isRegenerating,
                                    _SecondaryActionBtn(
                                      icon: Icons.auto_awesome,
                                      svgPath: AppAssets.icRegenerate,
                                      title: 'regenerate'.tr,
                                      isLoading: _isRegenerating,
                                      isDisabled: _isSaving,
                                      loadingText: 'generating'.tr,
                                      onTap: () {
                                        if (_isSaving || _isRegenerating) {
                                          return;
                                        }
                                        // Current result isn't saved yet:
                                        // confirm before replacing it.
                                        _confirmLeaveWithoutSaving(() {
                                          LogEventManager.logEvent(
                                            'result_regenerate_click',
                                          );
                                          final regenAdLabel = widget.isCard
                                              ? ADLabelKey.cardRegenerateButton
                                              : (widget.isVideo
                                                    ? ADLabelKey
                                                          .videoRegenerateButton
                                                    : widget.isAnniversary
                                                    ? ADLabelKey
                                                          .anniRegenerateButton
                                                    : ADLabelKey
                                                          .photoRegenerateButton);
                                          ADService.showActionAd(
                                            adLabel: regenAdLabel,
                                            onProceed: () async {
                                              if (!mounted) return;
                                              setState(
                                                () => _isRegenerating = true,
                                              );
                                              try {
                                                final result =
                                                    await GenerationScreen.startGenerationJob(
                                                      imageFile:
                                                          widget.beforeImage,
                                                      imageFile2:
                                                          widget.imageFile2,
                                                      template: widget.template,
                                                      customEndpoint:
                                                          widget.isCard
                                                          ? 'generations/card'
                                                          : 'generations/generate',
                                                      imageFieldName:
                                                          widget.isCard
                                                          ? 'image1'
                                                          : 'image_1',
                                                      generationType:
                                                          widget.isCard
                                                          ? 'card'
                                                          : widget.isAnniversary
                                                          ? 'anniversary'
                                                          : widget.isVideo
                                                          ? 'video'
                                                          : 'photo',
                                                      isRegenerate: true,
                                                    );
                                                if (!mounted) return;
                                                if (result != null) {
                                                  Get.off(
                                                    () => GenerationScreen(
                                                      imageFile:
                                                          widget.beforeImage,
                                                      imageFile2:
                                                          widget.imageFile2,
                                                      isVideo: widget.isVideo,
                                                      template: widget.template,
                                                      customEndpoint:
                                                          widget.isCard
                                                          ? 'generations/card'
                                                          : 'generations/generate',
                                                      imageFieldName:
                                                          widget.isCard
                                                          ? 'image1'
                                                          : 'image_1',
                                                      isRegenerate: true,
                                                      initialJobId:
                                                          result.jobId,
                                                      initialProgress: result
                                                          .initialProgress,
                                                      adLabel: widget.isCard
                                                          ? ADLabelKey
                                                                .cardGenerationScreen
                                                          : (widget.isVideo
                                                                ? ADLabelKey
                                                                      .videoGenerationScreen
                                                                : widget
                                                                      .isAnniversary
                                                                ? ADLabelKey
                                                                      .anniGenerationScreen
                                                                : ADLabelKey
                                                                      .photoGenerationScreen),
                                                    ),
                                                  );
                                                }
                                              } finally {
                                                if (mounted) {
                                                  setState(
                                                    () =>
                                                        _isRegenerating = false,
                                                  );
                                                }
                                              }
                                            },
                                          );
                                        }, source: 'regenerate');
                                      },
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _dimWhenBusy(
                                    _SecondaryActionBtn(
                                      icon: Icons.ios_share,
                                      title: AppStrings.share,
                                      isLoading: _isSharing,
                                      loadingText: AppStrings.share,
                                      isDisabled:
                                          _isSaving ||
                                          _isRegenerating ||
                                          _isSharing,
                                      onTap: () async {
                                        if (_isSaving ||
                                            _isRegenerating ||
                                            _isSharing ||
                                            ShareHelper.isSharing) {
                                          return;
                                        }
                                        final url = widget.resultUrl ?? '';
                                        if (url.isEmpty) {
                                          AppToast.showInfo(
                                            AppStrings.failedToShare,
                                          );
                                          return;
                                        }
                                        setState(() => _isSharing = true);
                                        LogEventManager.logEvent(
                                          'result_share_click',
                                        );
                                        try {
                                          await ShareHelper.shareNetworkMedia(
                                            url: url,
                                            isVideo: widget.isVideo,
                                            text: ShareTexts.forResult(
                                              isVideo: widget.isVideo,
                                              isCard: widget.isCard,
                                              isAnniversary:
                                                  widget.isAnniversary,
                                            ),
                                          );
                                        } catch (_) {
                                          if (mounted) {
                                            AppToast.showInfo(
                                              AppStrings.failedToShare,
                                            );
                                          }
                                        } finally {
                                          if (mounted) {
                                            setState(() => _isSharing = false);
                                          }
                                        }
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          SizedBox(height: 8.h),

                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16.w),
                            // Anniversary flow → anni_result_screen;
                            // templates photo / video → photo / video key.
                            child: DynamicAdWidget(
                              adLabel: widget.isAnniversary
                                  ? ADLabelKey.anniResultScreen
                                  : widget.isVideo
                                  ? ADLabelKey.videoResultScreen
                                  : ADLabelKey.photoResultScreen,
                            ),
                          ),

                          SizedBox(height: 8.h),

                          // ── More Images (Full Width Edge-to-Edge) ─────────
                          if (_isLoadingMore || _moreItems.isNotEmpty) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: CommonText.text(
                                  title: widget.isVideo
                                      ? 'moreVideos'.tr
                                      : 'moreImages'.tr,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  textColor: AppColors.blackColor,
                                ),
                              ),
                            ),
                            SizedBox(height: 8.h),

                            SizedBox(
                              height: 112.h,
                              child: ListView.separated(
                                scrollCacheExtent:
                                    const ScrollCacheExtent.pixels(1200),
                                scrollDirection: Axis.horizontal,
                                padding: EdgeInsets.symmetric(horizontal: 16.w),
                                itemCount: _isLoadingMore
                                    ? 4
                                    : _moreItems.length,
                                separatorBuilder: (_, _) =>
                                    SizedBox(width: 10.w),
                                itemBuilder: (context, index) {
                                  if (_isLoadingMore) {
                                    return Shimmer.fromColors(
                                      baseColor: const Color(0xFFD6D6E0),
                                      highlightColor: const Color(0xFFF5F5FA),
                                      child: Container(
                                        width: 98.w,
                                        decoration: BoxDecoration(
                                          color: AppColors.whiteColor,
                                          borderRadius: BorderRadius.circular(
                                            16.r,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  final item = _moreItems[index];
                                  final coverUrl =
                                      item['coverImage']?.toString() ?? '';
                                  return GestureDetector(
                                    onTap: () => _onMoreItemTap(item),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16.r),
                                      child: SizedBox(
                                        width: 98.w,
                                        child: coverUrl.isNotEmpty
                                            ? CachedNetworkImage(
                                                imageUrl: coverUrl,
                                                fit: BoxFit.contain,
                                                alignment: Alignment.topCenter,
                                                memCacheWidth: 400,
                                                fadeInDuration: Duration.zero,
                                                fadeOutDuration: Duration.zero,
                                                placeholder: (_, _) =>
                                                    Shimmer.fromColors(
                                                      baseColor: const Color(
                                                        0xFFD6D6E0,
                                                      ),
                                                      highlightColor:
                                                          const Color(
                                                            0xFFF5F5FA,
                                                          ),
                                                      child: Container(
                                                        color: AppColors
                                                            .whiteColor,
                                                      ),
                                                    ),
                                                errorWidget: (_, _, _) =>
                                                    Container(
                                                      color: AppColors
                                                          .captionCardBg,
                                                    ),
                                              )
                                            : Container(
                                                color: AppColors.captionCardBg,
                                              ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],

                          SizedBox(height: 16.h),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // While saving / regenerating: nothing on the screen can be tapped
          // (same as "Generate Card"; the active button shows its loader).
          if (_isBusy)
            const Positioned.fill(child: ModalBarrier(dismissible: false)),
        ],
      ),
    );
  }
}

class _OverlayCircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isSelected;

  const _OverlayCircleBtn({
    required this.icon,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: 1.0,
        child: Container(
          width: 30.r,
          height: 30.r,
          decoration: BoxDecoration(
            gradient: isSelected ? AppColors.primaryGradient : null,
            color: isSelected
                ? null
                : AppColors.blackColor.withValues(alpha: 0.45),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16.r, color: AppColors.whiteColor),
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.whiteColor : AppColors.transparentColor,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: CommonText.text(
          title: title,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          textColor: isSelected ? AppColors.blackColor : AppColors.whiteColor,
        ),
      ),
    );
  }
}

class _SecondaryActionBtn extends StatelessWidget {
  final IconData icon;
  final String? svgPath;
  final String title;
  final VoidCallback onTap;
  final bool isLoading;
  final bool isDisabled;
  final String? loadingText;

  const _SecondaryActionBtn({
    required this.icon,
    this.svgPath,
    required this.title,
    required this.onTap,
    this.isLoading = false,
    this.isDisabled = false,
    this.loadingText,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: (isLoading || isDisabled) ? null : onTap,
      child: Opacity(
        opacity: isDisabled ? 0.5 : 1.0,
        child: Container(
          // Side room so the icon and long labels (Malayalam, Tamil...)
          // stay inside the pill; the label shrinks to fit.
          padding: EdgeInsets.symmetric(vertical: 11.h, horizontal: 12.w),
          decoration: BoxDecoration(
            color: AppColors.backgroundColor,
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: AppColors.indicatorInactive, width: 1.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: 16.r,
                  height: 16.r,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.w,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primaryPink,
                    ),
                  ),
                ),
                SizedBox(width: 6.w),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: CommonText.text(
                      title: loadingText ?? title,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      textColor: AppColors.blackColor,
                      maxLines: 1,
                    ),
                  ),
                ),
              ] else ...[
                if (svgPath != null)
                  SvgPicture.asset(svgPath!, width: 17.r, height: 17.r)
                else
                  Icon(icon, size: 17.r, color: AppColors.blackColor),
                SizedBox(width: 6.w),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: CommonText.text(
                      title: title,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      textColor: AppColors.blackColor,
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
