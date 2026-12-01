import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../data/models/templates_api_model.dart';
import '../../services/api_service.dart';

class AnniversaryController extends GetxController {
  static List<TemplateCategoryModel> _cachedCategories = [];

  final RxInt selectedCategoryIndex = 0.obs;
  final ScrollController categoryScrollController = ScrollController();
  final RxBool isLoading = false.obs;
  final RxList<TemplateCategoryModel> categories =
      <TemplateCategoryModel>[].obs;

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
}
