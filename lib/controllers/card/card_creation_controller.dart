import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../data/models/templates_api_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/log_event_manager.dart';
import '../../ui/generation/generation_screen.dart';
import '../../utils/app_toast.dart';
import '../../utils/common_app_sheets.dart';
import '../../utils/common_photo_picker_sheet.dart';
import '../../utils/pref_service.dart';
import '../home/home_controller.dart';

class CardCreationController extends GetxController {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController venueController = TextEditingController();
  final FocusNode nameFocusNode = FocusNode();
  final FocusNode venueFocusNode = FocusNode();
  final RxString nameErrorText = ''.obs;
  final RxString venueErrorText = ''.obs;
  final RxString photoErrorText = ''.obs;
  final Rx<DateTime> celebrationDate = DateTime.now().obs;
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

  static const List<String> shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String get formattedDate {
    final d = celebrationDate.value;
    return '${d.day} ${shortMonths[d.month - 1]} ${d.year}';
  }

  void updateDate(int day, int month, int year) {
    if (isGenerating.value) return;
    final maxDay = DateTime(year, month + 1, 0).day;
    celebrationDate.value = DateTime(year, month, day.clamp(1, maxDay));
  }

  Future<void> pickPhoto() async {
    if (isGenerating.value) return;
    final path = await CommonPhotoPickerSheet.show();
    if (path != null && path.isNotEmpty) {
      if (selectedTemplate?.singleFace == true) {
        final detector = FaceDetector(options: FaceDetectorOptions());
        try {
          final inputImage = InputImage.fromFile(File(path));
          final faces = await detector.processImage(inputImage);
          if (faces.isEmpty) {
            AppToast.showError(
              'No face detected. Please upload a clear face photo.',
            );
            return;
          }
          if (faces.length > 1) {
            AppToast.showError(
              'Multiple faces detected. Please upload a single face photo.',
            );
            return;
          }
        } finally {
          await detector.close();
        }
      }
      selectedPhotoPath.value = path;
      photoErrorText.value = '';
    }
  }

  bool validateCardInputs() {
    if (isGenerating.value) return false;
    if (selectedPhotoPath.value.isEmpty) {
      photoErrorText.value = 'Please add a photo';
      return false;
    }
    final name = nameController.text.trim();
    if (name.isEmpty) {
      nameErrorText.value = 'Please enter full name';
      nameFocusNode.requestFocus();
      return false;
    }
    final requiredCredits = selectedTemplate?.credits ?? 1;
    final balance = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>().coinsCount.value
        : PrefService.getInt(PrefService.userCredits);
    if (balance < requiredCredits) {
      CommonAppSheets.showInsufficientCredits();
      return false;
    }
    return true;
  }

  Future<void> generateCard() async {
    if (!validateCardInputs()) return;
    final name = nameController.text.trim();
    final venue = venueController.text.trim();
    LogEventManager.logEvent('card_generate_click');
    nameFocusNode.unfocus();
    venueFocusNode.unfocus();
    isGenerating.value = true;
    try {
      final imageFile = File(selectedPhotoPath.value);
      final extraFields = <String, String>{
        'name': name,
        'date': formattedDate,
        'venue': venue,
      };
      final result = await GenerationScreen.startGenerationJob(
        imageFile: imageFile,
        template: selectedTemplate,
        customEndpoint: 'generations/card',
        imageFieldName: 'image1',
        extraFields: extraFields,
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
    venueController.dispose();
    nameFocusNode.dispose();
    venueFocusNode.dispose();
    super.onClose();
  }
}
