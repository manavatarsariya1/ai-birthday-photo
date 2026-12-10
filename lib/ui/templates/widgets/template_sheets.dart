import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../constant/app_assets.dart';
import '../../../constant/app_strings.dart';
import '../../../routes/app_routes.dart';
import '../../../services/paywall_flow_service.dart';
import '../../../services/ad_service/ad_label_key.dart';
import '../../../services/ad_service/ad_services.dart';
import '../../../services/ad_service/dynamic_ad_widget.dart';
import '../../../services/log_event_manager.dart';
import '../../../theme/app_colors.dart';
import '../../../utils/app_toast.dart';
import '../../../utils/common_button.dart';
import '../../../utils/common_photo_picker_sheet.dart';
import '../../../utils/common_text.dart';
import '../../../utils/pref_service.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../controllers/home/home_controller.dart';
import '../../../data/models/templates_api_model.dart';
import '../../../utils/common_app_sheets.dart';
import '../../crop/crop_screen.dart';
import '../../generation/generation_screen.dart';

class TemplateSheets {
  TemplateSheets._();

  static void showTipsSheet({
    bool isVideo = false,
    TemplateItemModel? template,
    String? adLabel,
  }) {
    if (PrefService.getBool(PrefService.hasSeenTipsSheet)) {
      showUploadPhotoSheet(
        isVideo: isVideo,
        template: template,
        adLabel: adLabel,
      );
      return;
    }
    PrefService.setValue(PrefService.hasSeenTipsSheet, true);
    LogEventManager.logEvent('tips_sheet_view');
    Get.bottomSheet(
      _TipsBottomSheet(isVideo: isVideo, template: template, adLabel: adLabel),
      isScrollControlled: true,
      backgroundColor: AppColors.transparentColor,
    );
  }

  static void showUploadPhotoSheet({
    bool isVideo = false,
    TemplateItemModel? template,
    String? adLabel,
  }) {
    LogEventManager.logEvent('upload_photo_sheet_view');
    Get.bottomSheet(
      _UploadPhotoBottomSheet(
        isVideo: isVideo,
        template: template,
        adLabel: adLabel,
      ),
      isScrollControlled: true,
      backgroundColor: AppColors.transparentColor,
    );
  }

  static Future<void> showImageSourceSheet({
    required ValueChanged<File> onImagePicked,
  }) async {
    LogEventManager.logEvent('image_source_sheet_view');
    final photoStatus = await Permission.photos.status;
    if (photoStatus.isPermanentlyDenied) {
      await CommonAppSheets.showPhotoAccess();
      return;
    }
    final path = await CommonPhotoPickerSheet.show();
    if (path != null && path.isNotEmpty) {
      onImagePicked(File(path));
    }
  }
}

class _TipsBottomSheet extends StatelessWidget {
  final bool isVideo;
  final TemplateItemModel? template;
  final String? adLabel;

  const _TipsBottomSheet({this.isVideo = false, this.template, this.adLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.borderColor,
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CommonText.text(
                      title: AppStrings.tipsTitle,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                    ),
                    SizedBox(height: 2.h),
                    CommonText.text(
                      title: AppStrings.tipsSubtitle,
                      fontSize: 11.5,
                      textColor: AppColors.blackColor.withValues(alpha: 0.55),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  LogEventManager.logClick('tips_sheet', 'close');
                  Get.back();
                },
                child: Container(
                  width: 28.r,
                  height: 28.r,
                  decoration: const BoxDecoration(
                    color: AppColors.backgroundColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16.r,
                    color: AppColors.blackColor.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          CommonText.text(
            title: AppStrings.recommended,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            textColor: AppColors.successColor,
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: _TipPhotoCard(
                  imagePath: AppAssets.suggestionApproval1,
                  label: AppStrings.frontFacing,
                  isGood: true,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _TipPhotoCard(
                  imagePath: AppAssets.suggestionApproval2,
                  label: AppStrings.goodLighting,
                  isGood: true,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _TipPhotoCard(
                  imagePath: AppAssets.suggestionApproval3,
                  label: AppStrings.sharpFocus,
                  isGood: true,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          CommonText.text(
            title: AppStrings.avoidThesePhotos,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            textColor: AppColors.errorColor,
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: _TipPhotoCard(
                  imagePath: AppAssets.suggestionReject1,
                  label: AppStrings.blurredFace,
                  isGood: false,
                  isBlurred: true,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _TipPhotoCard(
                  imagePath: AppAssets.suggestionReject2,
                  label: AppStrings.faceCovered,
                  isGood: false,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: _TipPhotoCard(
                  imagePath: AppAssets.suggestionReject3,
                  label: AppStrings.multiplePeople,
                  isGood: false,
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          CommonButton.primary(
            title: AppStrings.choosePhoto,
            onTap: () {
              LogEventManager.logEvent('tips_choose_photo_click');
              Get.back();
              TemplateSheets.showUploadPhotoSheet(
                isVideo: isVideo,
                template: template,
                adLabel: adLabel,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TipPhotoCard extends StatelessWidget {
  final String imagePath;
  final String label;
  final bool isGood;
  final bool isBlurred;

  const _TipPhotoCard({
    required this.imagePath,
    required this.label,
    required this.isGood,
    this.isBlurred = false,
  });

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(imagePath, fit: BoxFit.cover);

    return Column(
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: AspectRatio(
                aspectRatio: 0.85,
                child: isBlurred
                    ? ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
                        child: img,
                      )
                    : img,
              ),
            ),
            Positioned(
              top: 5.r,
              right: 5.r,
              child: Container(
                width: 18.r,
                height: 18.r,
                decoration: BoxDecoration(
                  color: isGood ? AppColors.successColor : AppColors.errorColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isGood ? Icons.check : Icons.close,
                  size: 11.r,
                  color: AppColors.whiteColor,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 4.h),
        // Long translations (e.g. "Verschwommenes Gesicht") shrink to fit
        // instead of being cut off.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: CommonText.text(
            title: label,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            textColor: AppColors.blackColor.withValues(alpha: 0.8),
            maxLines: 1,
          ),
        ),
      ],
    );
  }
}

class _UploadPhotoBottomSheet extends StatefulWidget {
  final bool isVideo;
  final TemplateItemModel? template;
  final String? adLabel;

  const _UploadPhotoBottomSheet({
    this.isVideo = false,
    this.template,
    this.adLabel,
  });

  @override
  State<_UploadPhotoBottomSheet> createState() =>
      _UploadPhotoBottomSheetState();
}

class _UploadPhotoBottomSheetState extends State<_UploadPhotoBottomSheet> {
  File? _selectedImage;
  File? _selectedImage2;
  bool _isGenerating = false;

  int get _imageCount => (widget.template?.imageCount ?? 1) >= 2 ? 2 : 1;

  String _genderLabelFor(int index) {
    final genders = widget.template?.imageGenders ?? const [];
    if (genders.isEmpty) return 'Any';
    final raw = index < genders.length ? genders[index] : genders.first;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Any';
    return trimmed[0].toUpperCase() + trimmed.substring(1).toLowerCase();
  }

  Widget _buildUploadBox({
    required File? imageFile,
    required String genderLabel,
    required ValueChanged<File> onPicked,
  }) {
    return GestureDetector(
      onTap: () {
        if (_isGenerating) return;
        TemplateSheets.showImageSourceSheet(
          onImagePicked: (file) async {
            final File? cropped = await Get.to<File?>(
              () => CropScreen(imageFile: file),
            );
            if (cropped == null || !mounted) return;
            if (widget.template?.singleFace == true) {
              final detector = FaceDetector(options: FaceDetectorOptions());
              try {
                final inputImage = InputImage.fromFile(cropped);
                final faces = await detector.processImage(inputImage);
                if (faces.isEmpty) {
                  AppToast.showInfo(AppStrings.noFaceDetectedUpload);
                  return;
                }
                if (faces.length > 1) {
                  AppToast.showInfo(AppStrings.multipleFacesDetectedUpload);
                  return;
                }
              } finally {
                await detector.close();
              }
            }
            if (mounted) {
              onPicked(cropped);
              if (Get.isRegistered<HomeController>()) {
                Get.find<HomeController>().fetchCredits();
              }
            }
          },
        );
      },
      child: CustomPaint(
        painter: _DashedRRectPainter(
          color: AppColors.uploadBorderPink,
          radius: 18.r,
          strokeWidth: 1.5.r,
        ),
        child: Container(
          width: double.infinity,
          height: 225.h,
          decoration: BoxDecoration(
            color: AppColors.backgroundColor.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: imageFile != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(17.r),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(imageFile, fit: BoxFit.cover),
                      Positioned(
                        top: 8.h,
                        right: 8.w,
                        child: Container(
                          padding: EdgeInsets.all(6.r),
                          decoration: BoxDecoration(
                            color: AppColors.blackColor.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.edit_rounded,
                            color: AppColors.whiteColor,
                            size: 16.r,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 58.r,
                          height: 58.r,
                          decoration: BoxDecoration(
                            color: AppColors.backgroundColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.uploadIconBorderPink,
                              width: 1.5.r,
                            ),
                          ),
                          child: Icon(
                            Icons.person,
                            size: 32.r,
                            color: AppColors.primaryPink.withValues(
                              alpha: 0.55,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -2.r,
                          bottom: -2.r,
                          child: Container(
                            width: 20.r,
                            height: 20.r,
                            decoration: const BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.add,
                              size: 13.r,
                              color: AppColors.whiteColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: CommonText.text(
                        title: AppStrings.addImage,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.blackColor,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundColor,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: CommonText.text(
                        title: genderLabel,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        textColor: AppColors.primaryPink,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: CommonText.text(
                        title: AppStrings.supportedFormats,
                        fontSize: 9.5,
                        textColor: AppColors.blackColor.withValues(alpha: 0.45),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isGenerating,
      // While generating, swallow vertical drags so the sheet can't be
      // swiped down closed either.
      child: GestureDetector(
        onVerticalDragStart: _isGenerating ? (_) {} : null,
        onVerticalDragUpdate: _isGenerating ? (_) {} : null,
        onVerticalDragEnd: _isGenerating ? (_) {} : null,
        child: Container(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.borderColor,
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CommonText.text(
                          title: AppStrings.pleaseSelectPhoto,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          textColor: AppColors.blackColor,
                        ),
                        SizedBox(height: 2.h),
                        CommonText.text(
                          title: AppStrings.pleaseSelectPhotoSubtitle,
                          fontSize: 11.5,
                          textColor: AppColors.blackColor.withValues(
                            alpha: 0.55,
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // Disabled (dimmed) while generating.
                  GestureDetector(
                    onTap: _isGenerating
                        ? null
                        : () {
                            LogEventManager.logClick(
                              'upload_photo_sheet',
                              'close',
                            );
                            Get.back();
                          },
                    child: AnimatedOpacity(
                      opacity: _isGenerating ? 0.4 : 1,
                      duration: const Duration(milliseconds: 150),
                      child: Container(
                        width: 28.r,
                        height: 28.r,
                        decoration: const BoxDecoration(
                          color: AppColors.backgroundColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.close,
                          size: 16.r,
                          color: AppColors.blackColor.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              // Add Image Box (1 or 2 based on imageCount)
              if (_imageCount == 2)
                Row(
                  children: [
                    Expanded(
                      child: _buildUploadBox(
                        imageFile: _selectedImage,
                        genderLabel: _genderLabelFor(0),
                        onPicked: (f) => setState(() => _selectedImage = f),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _buildUploadBox(
                        imageFile: _selectedImage2,
                        genderLabel: _genderLabelFor(1),
                        onPicked: (f) => setState(() => _selectedImage2 = f),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: 195.w,
                  height: 225.h,
                  child: _buildUploadBox(
                    imageFile: _selectedImage,
                    genderLabel: _genderLabelFor(0),
                    onPicked: (f) => setState(() => _selectedImage = f),
                  ),
                ),

              SizedBox(height: 14.h),

              // Credits Pill
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: AppColors.blackColor.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(AppAssets.coin, width: 16.r, height: 16.r),
                    SizedBox(width: 6.w),
                    Obx(() {
                      final balance = Get.isRegistered<HomeController>()
                          ? Get.find<HomeController>().coinsCount.value
                          : PrefService.getInt(PrefService.userCredits);
                      return CommonText.text(
                        title:
                            '${widget.template?.credits ?? 1} ${'credits'.tr.toUpperCase()}  |  ${'balanceColon'.tr} $balance',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        textColor: AppColors.whiteColor,
                      );
                    }),
                  ],
                ),
              ),

              // Hidden for premium users (live RevenueCat status).
              Obx(
                () => ADService.isSubscribed()
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: EdgeInsets.only(top: 12.h),
                        child: GestureDetector(
                          onTap: _isGenerating
                              ? null
                              : () {
                                  LogEventManager.logClick(
                                    'upload_photo_sheet',
                                    'premium',
                                  );
                                  PaywallFlowService.openInApp();
                                },
                          child: Opacity(
                            opacity: _isGenerating ? 0.5 : 1,
                            child: Container(
                              height: 50.h,
                              padding: EdgeInsets.symmetric(horizontal: 14.w),
                              decoration: BoxDecoration(
                                color: AppColors.photoPickerBg,
                                borderRadius: BorderRadius.circular(9999.r),
                                border: Border.all(
                                  color: AppColors.photoPickerBorder,
                                  width: 1.r,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28.r,
                                    height: 28.r,
                                    decoration: const BoxDecoration(
                                      gradient: AppColors.primaryGradient,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: EdgeInsets.all(6.r),
                                    child: SvgPicture.asset(
                                      AppAssets.icPremiumCrown,
                                      colorFilter: const ColorFilter.mode(
                                        AppColors.whiteColor,
                                        BlendMode.srcIn,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: CommonText.text(
                                                title: AppStrings.upgradeToPro,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                textColor: AppColors.blackColor,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            SizedBox(width: 6.w),
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 6.w,
                                                vertical: 2.h,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFD54F),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      9999.r,
                                                    ),
                                              ),
                                              child: CommonText.text(
                                                title: '50% OFF',
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w700,
                                                textColor: AppColors.blackColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                        CommonText.text(
                                          title: AppStrings.master4kRendering,
                                          fontSize: 10,
                                          textColor: AppColors.blackColor
                                              .withValues(alpha: 0.55),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  CommonText.text(
                                    title: '${AppStrings.claim} >',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    textColor: AppColors.primaryPink,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
              ),

              SizedBox(height: 16.h),

              CommonButton.primary(
                title: _selectedImage != null
                    ? (widget.isVideo ? 'generateVideo'.tr : 'generatePhoto'.tr)
                    : AppStrings.createNow,
                isLoading: _isGenerating,
                loadingText: 'generating'.tr,
                onTap: () async {
                  if (_isGenerating) return;
                  if (_selectedImage == null ||
                      (_imageCount == 2 && _selectedImage2 == null)) {
                    AppToast.showError('Please add a photo');
                    return;
                  }
                  setState(() => _isGenerating = true);
                  try {
                    if (widget.template?.singleFace == true) {
                      final detector = FaceDetector(
                        options: FaceDetectorOptions(),
                      );
                      try {
                        final filesToCheck = <File>[
                          _selectedImage!,
                          if (_imageCount == 2 && _selectedImage2 != null)
                            _selectedImage2!,
                        ];
                        for (final file in filesToCheck) {
                          final inputImage = InputImage.fromFile(file);
                          final faces = await detector.processImage(inputImage);
                          if (faces.isEmpty) {
                            AppToast.showInfo(AppStrings.noFaceDetectedUpload);
                            return;
                          }
                          if (faces.length > 1) {
                            AppToast.showInfo(
                              AppStrings.multipleFacesDetectedUpload,
                            );
                            return;
                          }
                        }
                      } finally {
                        await detector.close();
                      }
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isGenerating = false);
                    }
                  }
                  // Insufficient credits: backend returns INSUFFICIENT_CREDITS
                  // (handled in GenerationScreen.startGenerationJob).
                  LogEventManager.logEvent('upload_photo_generate_click');
                  final secondImage = _imageCount == 2 ? _selectedImage2 : null;
                  final generateAdLabel =
                      widget.adLabel == ADLabelKey.anniPhotoSelectSheet
                      ? ADLabelKey.anniGenerateButton
                      : (widget.isVideo
                            ? ADLabelKey.videoGenerateButton
                            : ADLabelKey.photoGenerateButton);
                  ADService.showActionAd(
                    adLabel: generateAdLabel,
                    onProceed: () async {
                      if (!mounted) return;
                      setState(() => _isGenerating = true);
                      try {
                        final result =
                            await GenerationScreen.startGenerationJob(
                              imageFile: _selectedImage!,
                              imageFile2: secondImage,
                              template: widget.template,
                              generationType:
                                  widget.adLabel ==
                                      ADLabelKey.anniPhotoSelectSheet
                                  ? 'anniversary'
                                  : (widget.isVideo ? 'video' : 'photo'),
                            );
                        if (!mounted) return;
                        if (result != null) {
                          Get.back();
                          Get.to(
                            () => GenerationScreen(
                              imageFile: _selectedImage!,
                              imageFile2: secondImage,
                              isVideo: widget.isVideo,
                              template: widget.template,
                              initialJobId: result.jobId,
                              initialProgress: result.initialProgress,
                              adLabel:
                                  widget.adLabel ==
                                      ADLabelKey.anniPhotoSelectSheet
                                  ? ADLabelKey.anniGenerationScreen
                                  : (widget.isVideo
                                        ? ADLabelKey.videoGenerationScreen
                                        : ADLabelKey.photoGenerationScreen),
                            ),
                          );
                        }
                      } finally {
                        if (mounted) {
                          setState(() => _isGenerating = false);
                        }
                      }
                    },
                  );
                },
              ),
              SizedBox(height: 6.h),
              DynamicAdWidget(
                adLabel:
                    widget.adLabel ??
                    (widget.isVideo
                        ? ADLabelKey.videoPhotoSelectSheet
                        : ADLabelKey.photoPhotoSelectSheet),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double strokeWidth;

  const _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) =>
      color != oldDelegate.color ||
      radius != oldDelegate.radius ||
      strokeWidth != oldDelegate.strokeWidth;
}
