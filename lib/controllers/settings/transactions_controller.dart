import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../constant/app_constant.dart';
import '../../data/models/credit_transaction_model.dart';
import '../../services/api_service.dart';
import '../../services/log_event_manager.dart';
import '../../utils/pref_service.dart';
import '../home/home_controller.dart';

/// Tabs on the Transactions screen. `apiValue` is the `entryType` filter
/// (null = all).
enum TxnFilter {
  all(null),
  credit('credit'),
  debit('debit');

  final String? apiValue;
  const TxnFilter(this.apiValue);
}

/// Paging state for one tab — each tab keeps its own list, so switching
/// tabs doesn't throw away what was already loaded.
class TxnTabState {
  final RxList<CreditTransaction> items = <CreditTransaction>[].obs;
  final RxBool isFirstLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasError = false.obs;
  bool loadedOnce = false;
  int page = 0;
  int totalPages = 1;

  /// Bumped on refresh so a slow old request can't overwrite new data.
  int requestToken = 0;

  bool get hasMore => page < totalPages;
}

class TransactionsController extends GetxController {
  static const int pageSize = 20;
  static const Duration tabAnimDuration = Duration(milliseconds: 320);
  static const Curve tabAnimCurve = Curves.easeOutCubic;

  final Rx<TxnFilter> selected = TxnFilter.all.obs;
  final RxInt credits = 0.obs;

  /// Swipeable pages (All | Credited | Debited).
  final PageController pageController = PageController();

  final Map<TxnFilter, TxnTabState> _tabs = {
    for (final f in TxnFilter.values) f: TxnTabState(),
  };

  /// One scroll controller per tab, so each list keeps its own position.
  final Map<TxnFilter, ScrollController> _scrolls = {
    for (final f in TxnFilter.values) f: ScrollController(),
  };

  TxnTabState get current => _tabs[selected.value]!;
  TxnTabState tab(TxnFilter f) => _tabs[f]!;
  ScrollController scrollFor(TxnFilter f) => _scrolls[f]!;

  @override
  void onInit() {
    super.onInit();
    LogEventManager.logEvent('transactions_view');
    // Show the last known balance at once; the API refreshes it.
    credits.value = PrefService.getInt(PrefService.userCredits);
    for (final f in TxnFilter.values) {
      _scrolls[f]!.addListener(() => _onScroll(f));
    }
    _loadFirstPage(TxnFilter.all);
  }

  @override
  void onClose() {
    for (final c in _scrolls.values) {
      c.dispose();
    }
    pageController.dispose();
    super.onClose();
  }

  /// Tab tap: slide to that page (the page change does the rest).
  void selectFilter(TxnFilter f) {
    if (selected.value == f) return;
    if (pageController.hasClients) {
      pageController.animateToPage(
        f.index,
        duration: tabAnimDuration,
        curve: tabAnimCurve,
      );
    } else {
      onPageChanged(f.index);
    }
  }

  /// Swipe or tab tap landed on a page.
  void onPageChanged(int index) {
    final f = TxnFilter.values[index];
    if (selected.value == f) return;
    LogEventManager.logEvent('transactions_filter', {'filter': f.name});
    selected.value = f;
    if (!tab(f).loadedOnce && !tab(f).isFirstLoading.value) {
      _loadFirstPage(f);
    }
  }

  /// Pull-to-refresh / retry for a tab.
  Future<void> refreshTab(TxnFilter f) => _loadFirstPage(f);

  void _onScroll(TxnFilter f) {
    final c = _scrolls[f]!;
    if (!c.hasClients) return;
    final pos = c.position;
    // Start the next page a bit before the end for smooth scrolling.
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      loadMore(f);
    }
  }

  Future<void> loadMore(TxnFilter f) async {
    final s = tab(f);
    if (!s.loadedOnce ||
        s.isFirstLoading.value ||
        s.isLoadingMore.value ||
        !s.hasMore) {
      return;
    }
    s.isLoadingMore.value = true;
    final token = s.requestToken;
    final result = await _fetch(f, s.page + 1);
    if (token != s.requestToken) return; // refreshed meanwhile
    s.isLoadingMore.value = false;
    if (result == null) return; // keep current list; scrolling retries
    s.page = result.page;
    s.totalPages = result.totalPages;
    // Skip rows we already have (data shifted between pages).
    final seen = s.items.map((e) => e.id).toSet();
    s.items.addAll(result.items.where((e) => !seen.contains(e.id)));
    _updateCredits(result.credits);
  }

  Future<void> _loadFirstPage(TxnFilter f) async {
    final s = tab(f);
    final token = ++s.requestToken;
    s.hasError.value = false;
    s.isLoadingMore.value = false;
    if (s.items.isEmpty) s.isFirstLoading.value = true;
    final result = await _fetch(f, 1);
    if (token != s.requestToken) return;
    s.isFirstLoading.value = false;
    if (result == null) {
      if (s.items.isEmpty) s.hasError.value = true;
      return;
    }
    s.loadedOnce = true;
    s.page = result.page;
    s.totalPages = result.totalPages;
    s.items.assignAll(result.items);
    _updateCredits(result.credits);
    // Short first page that doesn't fill the screen: fetch the next one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _scrolls[f]!;
      if (c.hasClients && c.position.maxScrollExtent <= 0) {
        loadMore(f);
      }
    });
  }

  Future<CreditTransactionPage?> _fetch(TxnFilter f, int page) async {
    try {
      final filter = f.apiValue == null ? '' : '&entryType=${f.apiValue}';
      final response = await ApiService.get(
        url:
            '${baseUrl}credits/transactions/my?page=$page&limit=$pageSize$filter',
      );
      if (response == null || response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['data'] is! Map) return null;
      return CreditTransactionPage.fromJson(
        Map<String, dynamic>.from(decoded['data'] as Map),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Transactions fetch error: $e');
      return null;
    }
  }

  void _updateCredits(int value) {
    credits.value = value;
    PrefService.setValue(PrefService.userCredits, value);
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().coinsCount.value = value;
    }
  }
}
