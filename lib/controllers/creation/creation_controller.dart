import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../constant/app_strings.dart';
import '../../data/models/creation_model.dart';
import '../../services/log_event_manager.dart';
import '../../utils/pref_service.dart';
import '../../utils/app_toast.dart';
import '../../utils/share_helper.dart';

class CreationController extends GetxController {
  static const String _storageKey = 'saved_creations_v1';

  final RxInt selectedTabIndex = 0.obs;
  final RxList<CreationItemModel> creations = <CreationItemModel>[].obs;
  final RxBool isSelectionMode = false.obs;
  final RxSet<String> selectedIds = <String>{}.obs;

  static List<String> get tabs => [
        AppStrings.tabPhoto,
        AppStrings.tabVideo,
        AppStrings.tabCard,
      ];

  @override
  void onInit() {
    super.onInit();
    _loadCreations();
    _selectFirstNonEmptyTab();
  }

  void _selectFirstNonEmptyTab() {
    if (creations.any((c) => c.type == 'photo')) {
      selectedTabIndex.value = 0;
    } else if (creations.any((c) => c.type == 'video')) {
      selectedTabIndex.value = 1;
    } else if (creations.any((c) => c.type == 'card')) {
      selectedTabIndex.value = 2;
    } else {
      selectedTabIndex.value = 0;
    }
  }

  void _loadCreations() {
    final raw = PrefService.getString(_storageKey);
    if (raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List;
      final loaded = list
          .map((e) => CreationItemModel.fromJson(e as Map<String, dynamic>))
          .where((item) => item.path.isNotEmpty && File(item.path).existsSync())
          .toList();
      creations.assignAll(loaded);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Load creations error: $e');
      }
    }
  }

  static Future<void> _persistList(List<CreationItemModel> list) async {
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    await PrefService.setValue(_storageKey, encoded);
  }

  static Future<Uint8List> burnWatermark(Uint8List imageBytes) async {
    try {
      final codec = await ui.instantiateImageCodec(imageBytes);
      final frame = await codec.getNextFrame();
      final srcImage = frame.image;
      final width = srcImage.width.toDouble();
      final height = srcImage.height.toDouble();

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImage(srcImage, Offset.zero, Paint());

      final fontSize = (width * 0.032).clamp(14.0, 42.0);
      final textPainter = TextPainter(
        text: TextSpan(
          text: AppStrings.watermarkLabel,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final padH = fontSize * 0.7;
      final padV = fontSize * 0.35;
      final margin = (width * 0.03).clamp(12.0, 36.0);
      final boxW = textPainter.width + padH * 2;
      final boxH = textPainter.height + padV * 2;
      final left = width - boxW - margin;
      final top = height - boxH - margin;

      final bgPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top, boxW, boxH),
          Radius.circular(boxH / 2),
        ),
        bgPaint,
      );
      textPainter.paint(canvas, Offset(left + padH, top + padV));

      final picture = recorder.endRecording();
      final outImage =
          await picture.toImage(srcImage.width, srcImage.height);
      final byteData =
          await outImage.toByteData(format: ui.ImageByteFormat.png);
      srcImage.dispose();
      outImage.dispose();
      if (byteData != null) {
        return byteData.buffer.asUint8List();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Watermark burn error: $e');
      }
    }
    return imageBytes;
  }

  static Future<CreationItemModel?> saveCreationFromUrl({
    required String url,
    required String type,
    required String id,
    bool includeWatermark = true,
  }) async {
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) return null;

      final docsDir = await getApplicationDocumentsDirectory();
      final creationsDir = Directory('${docsDir.path}/creations');
      if (!creationsDir.existsSync()) {
        creationsDir.createSync(recursive: true);
      }

      final ext = type == 'video' ? 'mp4' : 'png';
      final safeId = id.isNotEmpty
          ? id
          : DateTime.now().millisecondsSinceEpoch.toString();
      final filePath =
          '${creationsDir.path}/${safeId}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final bytesToSave = (type != 'video' && includeWatermark)
          ? await burnWatermark(response.bodyBytes)
          : response.bodyBytes;
      final file = File(filePath);
      await file.writeAsBytes(bytesToSave);

      try {
        if (type == 'video') {
          await Gal.putVideo(filePath);
        } else {
          await Gal.putImage(filePath);
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Gallery save error: $e');
        }
      }

      final item = CreationItemModel(
        id: safeId,
        path: filePath,
        type: type,
        createdAt: DateTime.now(),
      );

      final existingRaw = PrefService.getString(_storageKey);
      final List<CreationItemModel> list = [];
      if (existingRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(existingRaw) as List;
          list.addAll(
            decoded.map(
              (e) => CreationItemModel.fromJson(e as Map<String, dynamic>),
            ),
          );
        } catch (_) {}
      }
      list.insert(0, item);
      await _persistList(list);

      if (Get.isRegistered<CreationController>()) {
        Get.find<CreationController>().creations.insert(0, item);
      }
      return item;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Save creation error: $e');
      }
      return null;
    }
  }

  Future<void> shareCreation(CreationItemModel item) async {
    if (ShareHelper.isSharing) return;
    LogEventManager.logEvent('creation_share_click');
    if (item.path.isNotEmpty && File(item.path).existsSync()) {
      try {
        await ShareHelper.shareFiles(files: [XFile(item.path)]);
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Share creation error: $e');
        }
        AppToast.showError(AppStrings.failedToShare);
      }
    } else {
      AppToast.showError(AppStrings.fileNotFound);
    }
  }

  String get currentType {
    switch (selectedTabIndex.value) {
      case 1:
        return 'video';
      case 2:
        return 'card';
      default:
        return 'photo';
    }
  }

  List<CreationItemModel> get filteredCreations =>
      creations.where((c) => c.type == currentType).toList();

  Map<String, List<CreationItemModel>> get groupedCreations {
    final map = <String, List<CreationItemModel>>{};
    for (final item in filteredCreations) {
      map.putIfAbsent(item.sectionLabel, () => []).add(item);
    }
    return map;
  }

  void onTabChanged(int index) {
    selectedTabIndex.value = index;
    clearSelection();
  }

  void toggleSelection(String id) {
    if (!isSelectionMode.value) {
      isSelectionMode.value = true;
    }
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
      if (selectedIds.isEmpty) {
        isSelectionMode.value = false;
      }
    } else {
      selectedIds.add(id);
    }
  }

  void clearSelection() {
    isSelectionMode.value = false;
    selectedIds.clear();
  }

  void deleteSingle(String id) {
    LogEventManager.logEvent('creation_delete_single_click');
    final idx = creations.indexWhere((c) => c.id == id);
    if (idx >= 0) {
      final file = File(creations[idx].path);
      if (file.existsSync()) {
        file.deleteSync();
      }
      creations.removeAt(idx);
      _persistList(creations);
    }
    selectedIds.remove(id);
    if (selectedIds.isEmpty) {
      isSelectionMode.value = false;
    }
  }

  void deleteSelected() {
    LogEventManager.logEvent('creation_delete_multi_click', {
      'count': selectedIds.length,
    });
    for (final item in creations.where((c) => selectedIds.contains(c.id))) {
      final file = File(item.path);
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    creations.removeWhere((c) => selectedIds.contains(c.id));
    _persistList(creations);
    clearSelection();
    AppToast.showSuccess(AppStrings.deletedSuccessfully);
  }
}
