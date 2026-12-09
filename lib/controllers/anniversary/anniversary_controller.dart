import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../data/models/templates_api_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/api_service.dart';

class AnniversaryController extends GetxController {
  static List<TemplateCategoryModel> _cachedCategories = [];

  /// Name of the anniversary category that has this template (for the
  /// generation notifications). Empty when not loaded.
  static String categoryNameOf(String templateId) {
    if (templateId.isEmpty) return '';
    final cats = <TemplateCategoryModel>[
      if (Get.isRegistered<AnniversaryController>())
        ...Get.find<AnniversaryController>().categories,
      ..._cachedCategories,
    ];
    for (final cat in cats) {
      if (cat.templates.any((t) => t.id == templateId)) return cat.name.trim();
    }
    return '';
  }

  final RxInt selectedCategoryIndex = 0.obs;
  final ScrollController categoryScrollController = ScrollController();
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxList<TemplateCategoryModel> categories =
      <TemplateCategoryModel>[].obs;
  final Map<String, int> _pageByCatId = {};
  final Map<String, bool> _hasNextByCatId = {};

  List<TemplateItemModel> get currentTemplates {
    if (categories.isEmpty) return [];
    final idx = selectedCategoryIndex.value.clamp(0, categories.length - 1);
    return categories[idx].templates;
  }

  @override
  void onInit() {
    super.onInit();
    fetchAnniversaryTemplates();
  }

  Future<void> fetchAnniversaryTemplates({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedCategories.isNotEmpty) {
      categories.assignAll(_cachedCategories);
      isLoading.value = false;
      return;
    }
    if (!forceRefresh && categories.isNotEmpty) {
      isLoading.value = false;
      return;
    }
    if (categories.isEmpty) {
      isLoading.value = true;
    }
    try {
      final response = await ApiService.get(
        url: '${baseUrl}templates/app?type=anniversary',
      );
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final parsed = TemplatesApiResponse.fromJson(decoded);
        if (parsed.success) {
          _cachedCategories = List<TemplateCategoryModel>.from(parsed.data);
          categories.assignAll(parsed.data);
          selectedCategoryIndex.value = 0;
          if (categories.isNotEmpty) {
            await fetchCategoryAssets(
              categories[0],
              forceRefresh: forceRefresh,
            );
          }
          if (categoryScrollController.hasClients) {
            categoryScrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOut,
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Anniversary templates error: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchCategoryAssets(
    TemplateCategoryModel category, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && category.templates.isNotEmpty) return;
    isLoading.value = true;
    try {
      final response = await ApiService.get(
        url:
            '${baseUrl}subcategories/app/${category.id}/assets?page=1&limit=20',
      );
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final dataObj = decoded['data'];
        final dataList = dataObj is Map
            ? (dataObj['assets'] as List? ?? [])
            : (dataObj as List? ?? []);
        final assets = dataList
            .map(
              (e) => TemplateItemModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
        final meta = decoded['meta'];
        if (meta is Map) {
          _pageByCatId[category.id] = (meta['page'] as num?)?.toInt() ?? 1;
          _hasNextByCatId[category.id] = meta['hasNextPage'] == true;
        }
        category.templates
          ..clear()
          ..addAll(assets);
        categories.refresh();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Anniversary category assets error: $e');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMoreAssets() async {
    if (categories.isEmpty || isLoadingMore.value) return;
    final idx = selectedCategoryIndex.value.clamp(0, categories.length - 1);
    final category = categories[idx];
    if (_hasNextByCatId[category.id] != true) return;

    final nextPage = (_pageByCatId[category.id] ?? 1) + 1;
    isLoadingMore.value = true;
    try {
      final response = await ApiService.get(
        url:
            '${baseUrl}subcategories/app/${category.id}/assets?page=$nextPage&limit=20',
      );
      if (response != null && response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final dataObj = decoded['data'];
        final dataList = dataObj is Map
            ? (dataObj['assets'] as List? ?? [])
            : (dataObj as List? ?? []);
        final assets = dataList
            .map(
              (e) => TemplateItemModel.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList();
        final meta = decoded['meta'];
        if (meta is Map) {
          _pageByCatId[category.id] =
              (meta['page'] as num?)?.toInt() ?? nextPage;
          _hasNextByCatId[category.id] = meta['hasNextPage'] == true;
        } else {
          _hasNextByCatId[category.id] = false;
        }
        category.templates.addAll(assets);
        categories.refresh();
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Anniversary loadMore error: $e');
      }
    } finally {
      isLoadingMore.value = false;
    }
  }

  void onCategoryChanged(int index) {
    if (selectedCategoryIndex.value == index) return;
    ADService.showInterstitialOnCondition(
      adLabel: ADLabelKey.anniversaryCategoryTap,
      onProceed: () {
        selectedCategoryIndex.value = index;
        if (index >= 0 && index < categories.length) {
          fetchCategoryAssets(categories[index]);
        }
      },
    );
  }
}
