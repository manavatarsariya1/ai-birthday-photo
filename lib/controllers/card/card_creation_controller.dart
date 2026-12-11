import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../data/models/templates_api_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/log_event_manager.dart';
import '../../ui/crop/crop_screen.dart';
import '../../ui/generation/generation_screen.dart';
import '../../utils/app_toast.dart';
import '../../constant/app_strings.dart';
import '../../utils/common_photo_picker_sheet.dart';
import '../home/home_controller.dart';

class CardCreationController extends GetxController {
  final TextEditingController nameController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  final RxString nameErrorText = ''.obs;
  final RxString photoErrorText = ''.obs;
  final RxString selectedPhotoPath = ''.obs;
  final RxString templateImageUrl = ''.obs;
  final RxBool isGenerating = false.obs;
  TemplateItemModel? selectedTemplate;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      templateImageUrl.value = args['imageUrl']?.toString() ?? '';
      if (args['template'] is TemplateItemModel) {
        selectedTemplate = args['template'] as TemplateItemModel;
      }
    } else if (args is String) {
      templateImageUrl.value = args;
    }
  }

  // Generating state
  final RxInt progress = 0.obs;
  Timer? _timer;

  Future<void> pickPhoto() async {
    if (isGenerating.value) return;
    final picked = await CommonPhotoPickerSheet.show();
    if (picked == null || picked.isEmpty) return;
    // Same as the photo/video flow: crop before using the photo.
    final cropped = await Get.to<File?>(
      () => CropScreen(imageFile: File(picked)),
    );
    if (cropped == null) return;
    final path = cropped.path;
    if (selectedTemplate?.singleFace == true) {
      final detector = FaceDetector(options: FaceDetectorOptions());
      try {
        final inputImage = InputImage.fromFile(File(path));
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
    selectedPhotoPath.value = path;
    photoErrorText.value = '';
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().fetchCredits();
    }
  }

  /// Field text with runs of spaces / new lines collapsed to one space.
  static String _clean(String value) =>
      value.replaceAll(RegExp(r'\s+'), ' ').trim();

  String get cleanName => _clean(nameController.text);

  bool validateCardInputs() {
    if (isGenerating.value) return false;
    if (selectedPhotoPath.value.isEmpty) {
      photoErrorText.value = AppStrings.pleaseAddAPhoto;
      AppToast.showInfo(AppStrings.pleaseAddAPhoto);
      return false;
    }
    // Only the photo is required; the name is optional.
    // Insufficient credits: backend returns INSUFFICIENT_CREDITS
    // (handled in GenerationScreen.startGenerationJob).
    return true;
  }

  Future<void> generateCard() async {
    if (!validateCardInputs()) return;
    final name = cleanName;
    LogEventManager.logEvent('card_generate_click');
    nameFocusNode.unfocus();
    isGenerating.value = true;
    try {
      final imageFile = File(selectedPhotoPath.value);
      // Name is optional: sent only when the user typed one.
      final extraFields = <String, String>{if (name.isNotEmpty) 'name': name};
      final result = await GenerationScreen.startGenerationJob(
        imageFile: imageFile,
        template: selectedTemplate,
        customEndpoint: 'generations/card',
        imageFieldName: 'image1',
        extraFields: extraFields,
        generationType: 'card',
      );
      if (result != null) {
        Get.to(
          () => GenerationScreen(
            imageFile: imageFile,
            template: selectedTemplate,
            customEndpoint: 'generations/card',
            imageFieldName: 'image1',
            extraFields: extraFields,
            initialJobId: result.jobId,
            initialProgress: result.initialProgress,
            adLabel: ADLabelKey.cardGenerationScreen,
          ),
        );
      }
    } finally {
      isGenerating.value = false;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    nameController.dispose();
    nameFocusNode.dispose();
    super.onClose();
  }
}
