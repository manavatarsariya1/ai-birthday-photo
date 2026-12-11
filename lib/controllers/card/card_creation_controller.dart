import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/templates_api_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/log_event_manager.dart';
import '../../ui/crop/crop_screen.dart';
import '../../ui/generation/generation_screen.dart';
import '../../utils/app_toast.dart';
import '../../constant/app_strings.dart';
import '../../utils/common_photo_picker_sheet.dart';
import '../../utils/face_check.dart';
import '../home/home_controller.dart';

class CardCreationController extends GetxController {
  final TextEditingController nameController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  final RxString nameErrorText = ''.obs;
  final RxString photoErrorText = ''.obs;

  /// One path per photo slot ('' = not picked). Slot 1 is used only when
  /// the template needs 2 photos (`imageCount: 2`).
  final RxList<String> photoPaths = <String>['', ''].obs;

  /// Slots that are still empty after Generate was tapped (red border).
  final RxList<bool> photoSlotErrors = <bool>[false, false].obs;
  final RxString templateImageUrl = ''.obs;
  final RxBool isGenerating = false.obs;
  TemplateItemModel? selectedTemplate;

  /// Photos the template needs: 1, or 2 (e.g. male + female couple card).
  int get imageCount => (selectedTemplate?.imageCount ?? 1) >= 2 ? 2 : 1;

  /// Label for a slot from the template's `imageGenders`
  /// (male → "Add Male", female → "Add Female", else "Add Photo").
  String slotLabel(int slot) {
    final genders = selectedTemplate?.imageGenders ?? const <String>[];
    final raw = slot < genders.length ? genders[slot].trim().toLowerCase() : '';
    if (raw == 'male') return 'addMale'.tr;
    if (raw == 'female') return 'addFemale'.tr;
    return 'addPhoto'.tr;
  }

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

  Future<void> pickPhoto({int slot = 0}) async {
    if (isGenerating.value || slot < 0 || slot >= imageCount) return;
    final picked = await CommonPhotoPickerSheet.show();
    if (picked == null || picked.isEmpty) return;
    // Same as the photo/video flow: crop before using the photo.
    final cropped = await Get.to<File?>(
      () => CropScreen(imageFile: File(picked)),
    );
    if (cropped == null) return;
    final path = cropped.path;
    if (!await FaceCheck.validate(selectedTemplate, [File(path)])) return;
    photoPaths[slot] = path;
    photoSlotErrors[slot] = false;
    if (!photoSlotErrors.take(imageCount).contains(true)) {
      photoErrorText.value = '';
    }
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
    // Every photo slot of the template is required.
    var missing = false;
    for (var i = 0; i < imageCount; i++) {
      final empty = photoPaths[i].isEmpty;
      photoSlotErrors[i] = empty;
      if (empty) missing = true;
    }
    if (missing) {
      final message = imageCount == 2
          ? AppStrings.pleaseAddBothPhotos
          : AppStrings.pleaseAddAPhoto;
      photoErrorText.value = message;
      AppToast.showInfo(message);
      return false;
    }
    // Only the photos are required; the name is optional.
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
      final imageFile = File(photoPaths[0]);
      final imageFile2 = imageCount == 2 ? File(photoPaths[1]) : null;
      // Name is optional: sent only when the user typed one.
      final extraFields = <String, String>{if (name.isNotEmpty) 'name': name};
      final result = await GenerationScreen.startGenerationJob(
        imageFile: imageFile,
        imageFile2: imageFile2,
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
            imageFile2: imageFile2,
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
