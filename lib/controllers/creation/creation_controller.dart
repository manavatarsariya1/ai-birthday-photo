import 'dart:convert';
import 'dart:io';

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
import '../../utils/share_texts.dart';

class CreationController extends GetxController {
  static const String _storageKey = 'saved_creations_v1';

  final RxInt selectedTabIndex = 0.obs;
  final RxList<CreationItemModel> creations = <CreationItemModel>[].obs;
  final RxBool isSelectionMode = false.obs;
  final RxSet<String> selectedIds = <String>{}.obs;

  /// Swipe Photo ⇄ Video ⇄ Card. Created after the first tab is picked.
  late final PageController pageController;

  static const Duration tabAnimDuration = Duration(milliseconds: 320);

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
    pageController = PageController(initialPage: selectedTabIndex.value);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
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

  static Future<CreationItemModel?> saveCreationFromUrl({
    required String url,
    required String type,
    required String id,
    bool isAnniversary = false,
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
      final bytesToSave = response.bodyBytes;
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
        isAnniversary: isAnniversary,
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

  /// [logEvent] false when the caller logs its own share click
  /// (e.g. the saved-media screen), so one tap logs one event.
  Future<void> shareCreation(
    CreationItemModel item, {
    bool logEvent = true,
  }) async {
    if (ShareHelper.isSharing) return;
    if (logEvent) LogEventManager.logEvent('creation_share_click');
    if (item.path.isNotEmpty && File(item.path).existsSync()) {
      try {
        // File + the message for its feature + the app link.
        await ShareHelper.shareFiles(
          files: [XFile(item.path)],
          text: ShareTexts.forCreation(item),
        );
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

  String get currentType => typeForTab(selectedTabIndex.value);

  static String typeForTab(int index) {
    switch (index) {
      case 1:
        return 'video';
      case 2:
        return 'card';
      default:
        return 'photo';
    }
  }

  /// Section → items for one tab (each swipe page builds its own).
  Map<String, List<CreationItemModel>> groupedFor(int tabIndex) {
    final type = typeForTab(tabIndex);
    final map = <String, List<CreationItemModel>>{};
    for (final item in creations.where((c) => c.type == type)) {
      map.putIfAbsent(item.sectionLabel, () => []).add(item);
    }
    return map;
  }

  List<CreationItemModel> get filteredCreations =>
      creations.where((c) => c.type == currentType).toList();

  Map<String, List<CreationItemModel>> get groupedCreations =>
      groupedFor(selectedTabIndex.value);

  /// Tab tap: slide to that page (the page change does the rest).
  void onTabChanged(int index) {
    if (pageController.hasClients) {
      pageController.animateToPage(
        index,
        duration: tabAnimDuration,
        curve: Curves.easeOutCubic,
      );
    } else {
      onPageChanged(index);
    }
  }

  /// Swipe or tap landed on a tab.
  void onPageChanged(int index) {
    if (selectedTabIndex.value == index) return;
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
