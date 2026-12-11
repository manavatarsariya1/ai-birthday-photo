import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../constant/app_strings.dart';
import '../../data/models/templates_api_model.dart';
import '../../routes/app_routes.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/api_service.dart';
import '../../services/log_event_manager.dart';
import '../../ui/templates/widgets/template_sheets.dart';
import '../../utils/video_cache_manager.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class TemplatesController extends GetxController {
  final RxInt selectedTypeIndex = 0.obs;
  final RxInt selectedCategoryIndex = 0.obs;
  final ScrollController categoryScrollController = ScrollController();
  String? _pendingCategoryId;
  int _fetchRequestId = 0;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxList<TemplateCategoryModel> apiCategories =
      <TemplateCategoryModel>[].obs;
  final Map<int, List<TemplateCategoryModel>> _cachedByType = {};
  final Map<String, List<TemplateItemModel>> _cachedAssetsByCatId = {};
  final RxBool isLoadingAssets = false.obs;

  /// Name of the category (sub-category from the backend) that has this
  /// template, e.g. "Baby" — for the generation notifications. Empty when
  /// not loaded here.
  String categoryNameOf(String templateId) {
    if (templateId.isEmpty) return '';
    final cats = <TemplateCategoryModel>[
      ...apiCategories,
      for (final list in _cachedByType.values) ...list,
    ];
    for (final cat in cats) {
      final cached = _cachedAssetsByCatId[cat.id] ?? const [];
      if (cat.templates.any((t) => t.id == templateId) ||
          cached.any((t) => t.id == templateId)) {
        return cat.name.trim();
      }
    }
    return '';
  }

  List<String> get types => [
    AppStrings.tabPhoto,
    AppStrings.tabVideo,
    AppStrings.tabCard,
  ];

  bool get isVideoMode => selectedTypeIndex.value == 1;

  String get _currentTypeQuery {
    switch (selectedTypeIndex.value) {
      case 1:
        return 'video';
      case 2:
        return 'card';
      default:
        return 'photo';
    }
  }

  List<String> get categories => apiCategories.map((e) => e.name).toList();

  List<TemplateItemModel> get currentTemplates {
    if (apiCategories.isEmpty) return [];
    final idx = selectedCategoryIndex.value.clamp(0, apiCategories.length - 1);
    return apiCategories[idx].templates;
  }

  @override
  void onInit() {
    super.onInit();
    fetchTemplates();
  }

  Future<void> fetchTemplates({bool forceRefresh = false}) async {
    final int typeIndex = selectedTypeIndex.value;
    final cached = _cachedByType[typeIndex];
    if (!forceRefresh && cached != null && cached.isNotEmpty) {
      apiCategories.assignAll(cached);
      isLoading.value = false;
      if (_pendingCategoryId != null) {
        final idx = apiCategories.indexWhere((c) => c.id == _pendingCategoryId);
        selectedCategoryIndex.value = idx >= 0 ? idx : 0;
        _pendingCategoryId = null;
      }
      final selected = apiCategories[selectedCategoryIndex.value];
      _markCategoryVisited(selected.id);
      await fetchCategoryAssets(selected, forceRefresh: false);
      return;
    }

    final int requestId = ++_fetchRequestId;
    if (apiCategories.isEmpty) {
      isLoading.value = true;
    }
    try {
      final response = await ApiService.get(
        url: '${baseUrl}templates/app?type=$_currentTypeQuery&page=1&limit=20',
      );
      if (requestId != _fetchRequestId) return;
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final parsed = TemplatesApiResponse.fromJson(decoded);
        if (parsed.success) {
          _cachedByType[typeIndex] = List<TemplateCategoryModel>.from(
            parsed.data,
          );
          apiCategories.assignAll(parsed.data);
          if (_pendingCategoryId != null) {
            final idx = apiCategories.indexWhere(
              (c) => c.id == _pendingCategoryId,
            );
            selectedCategoryIndex.value = idx >= 0 ? idx : 0;
            _pendingCategoryId = null;
          } else {
            selectedCategoryIndex.value = 0;
            if (categoryScrollController.hasClients) {
              categoryScrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut,
              );
            }
          }
          if (apiCategories.isNotEmpty) {
            final selected = apiCategories[selectedCategoryIndex.value];
            _markCategoryVisited(selected.id);
            await fetchCategoryAssets(selected, forceRefresh: forceRefresh);
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Templates fetch error: $e');
      }
    } finally {
      if (requestId == _fetchRequestId) {
        isLoading.value = false;
      }
    }
  }

  void selectTypeAndCategory(String type, String categoryId) {
    final normalized = type.toLowerCase().trim();
    final typeIndex = normalized == 'video'
        ? 1
        : normalized == 'card'
        ? 2
        : 0;

    if (selectedTypeIndex.value == typeIndex && apiCategories.isNotEmpty) {
      final idx = apiCategories.indexWhere((c) => c.id == categoryId);
      if (idx >= 0) {
        onCategoryChanged(idx);
        return;
      }
    }

    _pendingCategoryId = categoryId;
    if (selectedTypeIndex.value != typeIndex) {
      isLoading.value = true;
      selectedTypeIndex.value = typeIndex;
      selectedCategoryIndex.value = 0;
      apiCategories.clear();
    }
    fetchTemplates();
  }

  void resetToFirstCategory() {
    selectedCategoryIndex.value = 0;
    if (categoryScrollController.hasClients) {
      categoryScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  /// [fromTap] is true only for the user's tap on the type tab, so
  /// switches made from code (Home shortcuts) are not counted as clicks.
  void onTypeChanged(int index, {bool fromTap = false}) {
    if (selectedTypeIndex.value == index) return;
    selectedTypeIndex.value = index;
    selectedCategoryIndex.value = 0;
    visitedCategoryIds.clear();
    if (fromTap) {
      LogEventManager.logEvent('templates_type_click', {'type': types[index]});
    }
    final cached = _cachedByType[index];
    if (cached != null && cached.isNotEmpty) {
      apiCategories.assignAll(cached);
      isLoading.value = false;
      if (apiCategories.isNotEmpty) {
        _markCategoryVisited(apiCategories.first.id);
        fetchCategoryAssets(apiCategories.first);
      }
      return;
    }
    isLoading.value = true;
    apiCategories.clear();
    fetchTemplates();
  }

  /// Categories kept built (scroll position kept, shown at once on
  /// return). Video players run only in the shown one; the others keep just
  /// their thumbnails.
  static const int _maxKeptCategories = 4;

  void _markCategoryVisited(String catId) {
    visitedCategoryIds.remove(catId);
    visitedCategoryIds.add(catId);
    while (visitedCategoryIds.length > _maxKeptCategories) {
      visitedCategoryIds.remove(visitedCategoryIds.first);
    }
  }

  /// Video tab: download the small thumbnails of the page now (shown at
  /// once later), and only the first few videos (the rest load when they
  /// come on screen) — downloading many videos at once made the tab laggy.
  void _prefetchVideoAssets(List<TemplateItemModel> items) {
    if (!isVideoMode || items.isEmpty) return;
    if (kDebugMode) {
      final missing = items.where((t) => !t.thumbnail.startsWith('http'));
      debugPrint(
        '[Templates] ${items.length} videos, ${missing.length} without '
        'thumbnail (server: $baseUrl)',
      );
    }
    for (final t in items) {
      if (t.thumbnail.startsWith('http')) {
        DefaultCacheManager().downloadFile(t.thumbnail).ignore();
      }
    }
    AppVideoCache.prefetch(items.map((e) => e.image), limit: 4);
  }

  Future<void> fetchCategoryAssets(
    TemplateCategoryModel cat, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedAssetsByCatId.containsKey(cat.id)) {
      if (cat.templates.isEmpty) {
        cat.templates.addAll(_cachedAssetsByCatId[cat.id]!);
        apiCategories.refresh();
      }
      isLoadingAssets.value = false;
      _prefetchVideoAssets(_cachedAssetsByCatId[cat.id] ?? cat.templates);
      return;
    }

    if (cat.templates.isEmpty) {
      isLoadingAssets.value = true;
    }
    try {
      final response = await ApiService.get(
        url: '${baseUrl}subcategories/app/${cat.id}/assets?page=1&limit=20',
      );
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == true && decoded['data'] is Map) {
          final data = decoded['data'] as Map<String, dynamic>;
          final rawAssets = data['assets'] as List? ?? const [];
          final parsedAssets = rawAssets
              .whereType<Map<String, dynamic>>()
              .map(TemplateItemModel.fromJson)
              .toList();
          final meta = decoded['meta'] as Map<String, dynamic>?;
          final page = (meta?['page'] as num?)?.toInt() ?? 1;
          final totalPages = (meta?['totalPages'] as num?)?.toInt() ?? 1;
          final hasNextPage = meta?['hasNextPage'] == true || page < totalPages;

          cat.templates
            ..clear()
            ..addAll(parsedAssets);
          cat.page = page;
          cat.totalPages = totalPages;
          cat.hasNextPage = hasNextPage;
          _cachedAssetsByCatId[cat.id] = List<TemplateItemModel>.from(
            parsedAssets,
          );
          apiCategories.refresh();
          _prefetchVideoAssets(parsedAssets);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Category assets fetch error: $e');
      }
    } finally {
      isLoadingAssets.value = false;
    }
  }

  /// Pull to refresh: reload only the sub-category on screen (page 1 of its
  /// assets), keeping the user on it. With no categories yet, reload them.
  Future<void> refreshCurrentCategory() async {
    if (apiCategories.isEmpty) {
      await fetchTemplates(forceRefresh: true);
      return;
    }
    final catIdx = selectedCategoryIndex.value.clamp(
      0,
      apiCategories.length - 1,
    );
    await fetchCategoryAssets(apiCategories[catIdx], forceRefresh: true);
  }

  Future<void> loadMoreTemplatesForCurrentCategory() async {
    if (isLoadingMore.value || apiCategories.isEmpty) return;
    final catIdx = selectedCategoryIndex.value.clamp(
      0,
      apiCategories.length - 1,
    );
    final cat = apiCategories[catIdx];
    if (!cat.hasNextPage) return;

    final int nextPage = cat.page + 1;
    isLoadingMore.value = true;
    try {
      final response = await ApiService.get(
        url:
            '${baseUrl}subcategories/app/${cat.id}/assets?page=$nextPage&limit=20',
      );
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        if (decoded['success'] == true && decoded['data'] is Map) {
          final data = decoded['data'] as Map<String, dynamic>;
          final rawAssets = data['assets'] as List? ?? const [];
          final parsedAssets = rawAssets
              .whereType<Map<String, dynamic>>()
              .map(TemplateItemModel.fromJson)
              .toList();
          final meta = decoded['meta'] as Map<String, dynamic>?;
          final page = (meta?['page'] as num?)?.toInt() ?? nextPage;
          final totalPages =
              (meta?['totalPages'] as num?)?.toInt() ?? cat.totalPages;
          final hasNextPage = meta?['hasNextPage'] == true || page < totalPages;

          final existingIds = cat.templates.map((t) => t.id).toSet();
          final newItems = parsedAssets
              .where((t) => !existingIds.contains(t.id))
              .toList();
          cat.templates.addAll(newItems);
          cat.page = page;
          cat.totalPages = totalPages;
          cat.hasNextPage = hasNextPage;
          _cachedAssetsByCatId[cat.id] = List<TemplateItemModel>.from(
            cat.templates,
          );
          apiCategories.refresh();
          _prefetchVideoAssets(newItems);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Templates load more error: $e');
      }
    } finally {
      isLoadingMore.value = false;
    }
  }

  void onCategoryChanged(int index) {
    if (selectedCategoryIndex.value == index) return;
    ADService.showInterstitialOnCondition(
      adLabel: ADLabelKey.templateCategoryTap,
      onProceed: () {
        if (index >= 0 && index < apiCategories.length) {
          final catId = apiCategories[index].id;
          _markCategoryVisited(catId);
          if (!_cachedAssetsByCatId.containsKey(catId)) {
            isLoadingAssets.value = true;
          }
        }
        selectedCategoryIndex.value = index;
        if (index >= 0 && index < apiCategories.length) {
          fetchCategoryAssets(apiCategories[index]);
        }
        LogEventManager.logEvent('templates_category_click', {
          'category': categories[index],
        });
      },
    );
  }

  final visitedCategoryIds = <String>{}.obs;

  List<TemplateItemModel> templatesForCategory(int catIndex) {
    if (catIndex < 0 || catIndex >= apiCategories.length) return [];
    return _cachedAssetsByCatId[apiCategories[catIndex].id] ?? [];
  }

  void onTemplateTap(int index) {
    LogEventManager.logEvent('templates_item_click', {
      'index': index,
      'type': types[selectedTypeIndex.value],
      'category': categories[selectedCategoryIndex.value],
    });
    final items = currentTemplates;
    final template = (items.isNotEmpty && index < items.length)
        ? items[index]
        : null;
    if (selectedTypeIndex.value == 2) {
      final imageUrl = template?.image ?? '';
      Get.toNamed(
        AppRoutes.addCardDetails,
        arguments: {'imageUrl': imageUrl, 'template': template},
      );
      return;
    }
    TemplateSheets.showTipsSheet(
      isVideo: isVideoMode,
      template: template,
      adLabel: isVideoMode
          ? ADLabelKey.videoPhotoSelectSheet
          : ADLabelKey.photoPhotoSelectSheet,
    );
  }
}
