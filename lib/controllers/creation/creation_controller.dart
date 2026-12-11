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
import '../../utils/media_type_sniffer.dart';
import '../../utils/share_helper.dart';
import '../../utils/share_texts.dart';

class CreationController extends GetxController {
  static const String _storageKey = 'saved_creations_v1';

  /// New items whose tab was already opened (no more dot on that tab).
  static const String _tabSeenKey = 'creation_tab_seen_ids_v1';
  final RxSet<String> _tabSeenIds = <String>{}.obs;
  Worker? _newItemsWorker;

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
    _repairMislabeled();
    _loadTabSeen();
    _selectFirstNonEmptyTab();
    pageController = PageController(initialPage: selectedTabIndex.value);
    markTabSeen(selectedTabIndex.value);
    // A result saved while this tab is open: it is being looked at.
    _newItemsWorker = ever<List<CreationItemModel>>(
      creations,
      (_) => markTabSeen(selectedTabIndex.value),
    );
  }

  @override
  void onClose() {
    _newItemsWorker?.dispose();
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
      _updateUnseen(loaded);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Load creations error: $e');
      }
    }
  }

  /// Older saves trusted the flow, so a video could be stored as a photo
  /// (.png that shows a broken image). Fixes such items from their bytes.
  Future<void> _repairMislabeled() async {
    for (final item in creations.toList()) {
      final fixed = await _repaired(item);
      if (fixed != null) await _replaceStored(fixed);
    }
  }

  /// [item] with its real type and file extension, or null if it is right.
  static Future<CreationItemModel?> _repaired(CreationItemModel item) async {
    final bytes = await MediaTypeSniffer.head(item.path);
    final isVideo = MediaTypeSniffer.isVideoBytes(bytes);
    if (isVideo == null) return null;
    final wasVideo = item.type == 'video';
    if (isVideo == wasVideo) return null;
    final ext = isVideo ? 'mp4' : MediaTypeSniffer.imageExt(bytes);
    final dot = item.path.lastIndexOf('.');
    final base = dot > item.path.lastIndexOf('/')
        ? item.path.substring(0, dot)
        : item.path;
    var newPath = '$base.$ext';
    try {
      if (newPath != item.path) {
        newPath = (await File(item.path).rename(newPath)).path;
      }
    } catch (_) {
      newPath = item.path;
    }
    return item.copyWith(path: newPath, type: isVideo ? 'video' : 'photo');
  }

  static Future<void> _persistList(List<CreationItemModel> list) async {
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    await PrefService.setValue(_storageKey, encoded);
  }

  /// Creations not opened yet, for the badges (Home tool, Settings, tabs).
  static final RxInt unseenCount = 0.obs;

  static Future<List<CreationItemModel>> _readStored() async {
    final raw = PrefService.getString(_storageKey);
    if (raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded
          .map((e) => CreationItemModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static void _updateUnseen(List<CreationItemModel> list) {
    unseenCount.value = list
        .where((c) => c.isNew && c.path.isNotEmpty && File(c.path).existsSync())
        .length;
  }

  /// Reads the badge count from storage (app start).
  static Future<void> refreshUnseen() async {
    _updateUnseen(await _readStored());
  }

  static CreationItemModel? findStored(String id) {
    if (id.isEmpty) return null;
    final raw = PrefService.getString(_storageKey);
    if (raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List;
      for (final e in decoded) {
        final item = CreationItemModel.fromJson(e as Map<String, dynamic>);
        if (item.id == id &&
            item.path.isNotEmpty &&
            File(item.path).existsSync()) {
          return item;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Replaces one saved item (storage + open list).
  static Future<void> _replaceStored(CreationItemModel item) async {
    final list = await _readStored();
    final i = list.indexWhere((c) => c.id == item.id);
    if (i < 0) return;
    list[i] = item;
    await _persistList(list);
    _updateUnseen(list);
    if (Get.isRegistered<CreationController>()) {
      final open = Get.find<CreationController>().creations;
      final j = open.indexWhere((c) => c.id == item.id);
      if (j >= 0) open[j] = item;
    }
  }

  /// Opened (preview / result screen): no more "New".
  static Future<void> markSeen(String id) async {
    final item = findStored(id);
    if (item == null || !item.isNew) return;
    await _replaceStored(item.copyWith(isNew: false));
  }

  /// Puts a saved creation in the phone gallery. Returns whether it worked.
  static Future<bool> saveToGallery(CreationItemModel item) async {
    if (item.path.isEmpty || !File(item.path).existsSync()) return false;
    try {
      if (item.type == 'video') {
        await Gal.putVideo(item.path);
      } else {
        await Gal.putImage(item.path);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Gallery save error: $e');
      return false;
    }
    if (!item.savedToGallery) {
      await _replaceStored(item.copyWith(savedToGallery: true));
    }
    return true;
  }

  /// Downloads a result into Creations. One item per job: when [id] is
  /// already saved it is reused (no second copy).
  ///
  /// [toGallery]: also put it in the phone gallery (Save button). Results
  /// saved automatically use false and [isNew] true.
  static Future<CreationItemModel?> saveCreationFromUrl({
    required String url,
    required String type,
    required String id,
    bool isAnniversary = false,
    bool toGallery = true,
    bool isNew = false,
  }) async {
    try {
      final existing = findStored(id);
      if (existing != null) {
        var item = existing;
        final fixed = await _repaired(item);
        if (fixed != null) {
          item = fixed;
          await _replaceStored(item);
        }
        if (!isNew && item.isNew) {
          item = item.copyWith(isNew: false);
          await _replaceStored(item);
        }
        // Save button: every tap saves again (as many times as wanted).
        if (toGallery) {
          await saveToGallery(item);
          item = item.copyWith(savedToGallery: true);
        }
        return item;
      }

      final response = await http
          .get(Uri.parse(url))
          .timeout(const Duration(minutes: 2));
      if (response.statusCode != 200) return null;

      final docsDir = await getApplicationDocumentsDirectory();
      final creationsDir = Directory('${docsDir.path}/creations');
      if (!creationsDir.existsSync()) {
        creationsDir.createSync(recursive: true);
      }

      // The real kind from what the backend sent (not only the flow): a
      // video template in the Photo tab still saves as a video.
      final bytes = response.bodyBytes;
      final isVideo = MediaTypeSniffer.resultIsVideo(
        bytes: bytes.length > 16 ? bytes.sublist(0, 16) : bytes,
        contentType: response.headers['content-type'],
        url: url,
        expectedVideo: type == 'video',
      );
      if (isVideo) {
        type = 'video';
      } else if (type == 'video') {
        type = 'photo';
      }
      final ext = isVideo ? 'mp4' : MediaTypeSniffer.imageExt(bytes);
      final safeId = id.isNotEmpty
          ? id
          : DateTime.now().millisecondsSinceEpoch.toString();
      final filePath =
          '${creationsDir.path}/${safeId}_${DateTime.now().millisecondsSinceEpoch}.$ext';
      await File(filePath).writeAsBytes(response.bodyBytes);

      var savedToGallery = false;
      if (toGallery) {
        try {
          if (type == 'video') {
            await Gal.putVideo(filePath);
          } else {
            await Gal.putImage(filePath);
          }
          savedToGallery = true;
        } catch (e) {
          if (kDebugMode) {
            debugPrint('Gallery save error: $e');
          }
        }
      }

      final item = CreationItemModel(
        id: safeId,
        path: filePath,
        type: type,
        createdAt: DateTime.now(),
        isAnniversary: isAnniversary,
        isNew: isNew,
        savedToGallery: savedToGallery,
      );

      final list = await _readStored();
      list.removeWhere((c) => c.id == safeId);
      list.insert(0, item);
      await _persistList(list);
      _updateUnseen(list);

      if (Get.isRegistered<CreationController>()) {
        final open = Get.find<CreationController>().creations;
        open.removeWhere((c) => c.id == safeId);
        open.insert(0, item);
      }
      return item;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Save creation error: $e');
      }
      return null;
    }
  }

  /// "New" items in one tab (Photo / Video / Card).
  int newCountFor(int tabIndex) {
    final type = typeForTab(tabIndex);
    return creations.where((c) => c.type == type && c.isNew).length;
  }

  void _loadTabSeen() {
    try {
      final raw = PrefService.getString(_tabSeenKey);
      if (raw.isEmpty) return;
      _tabSeenIds.addAll((jsonDecode(raw) as List).map((e) => e.toString()));
    } catch (_) {}
  }

  /// Dot on a tab: it has new results the user hasn't seen in that tab
  /// yet. Goes away once the tab is opened (new results bring it back).
  bool hasDotFor(int tabIndex) {
    final type = typeForTab(tabIndex);
    return creations.any(
      (c) => c.type == type && c.isNew && !_tabSeenIds.contains(c.id),
    );
  }

  /// The tab was opened: its current new results no longer show the dot.
  void markTabSeen(int tabIndex) {
    final type = typeForTab(tabIndex);
    final ids = creations
        .where((c) => c.type == type && c.isNew && !_tabSeenIds.contains(c.id))
        .map((c) => c.id)
        .toList();
    if (ids.isEmpty) return;
    _tabSeenIds.addAll(ids);
    // Only ids still marked new matter; keep the list small.
    final keep = _tabSeenIds
        .where((id) => creations.any((c) => c.id == id && c.isNew))
        .toList();
    PrefService.setValue(_tabSeenKey, jsonEncode(keep));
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
    markTabSeen(index);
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
      _updateUnseen(creations);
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
    _updateUnseen(creations);
    clearSelection();
    AppToast.showSuccess(AppStrings.deletedSuccessfully);
  }
}
