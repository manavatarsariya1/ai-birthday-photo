import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shimmer/shimmer.dart';

import '../../constant/app_assets.dart';
import '../../constant/app_strings.dart';
import '../../controllers/settings/transactions_controller.dart';
import '../../data/models/credit_transaction_model.dart';
import '../../services/ad_service/ad_label_key.dart';
import '../../services/ad_service/ad_services.dart';
import '../../services/ad_service/back_ad_pop_scope.dart';
import '../../services/analytics/analytics_screen.dart';
import '../../services/analytics/screen_analytics_mixin.dart';
import '../../services/log_event_manager.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_text.dart';

/// Credit history: balance card, All / Credited / Debited tabs, and a
/// date-grouped list that loads 20 rows at a time as you scroll.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();

  /// Date headers ("Today", "Yesterday", "04/12/2026") between rows.
  static List<Object> _buildRows(List<CreditTransaction> items) {
    final rows = <Object>[];
    String? lastLabel;
    for (final t in items) {
      final label = _dateLabel(t.createdAt);
      if (label != lastLabel) {
        rows.add(label);
        lastLabel = label;
      }
      rows.add(t);
    }
    return rows;
  }

  static String _dateLabel(DateTime? d) {
    if (d == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return AppStrings.today;
    if (diff == 1) return AppStrings.yesterday;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with ScreenAnalyticsMixin<TransactionsScreen> {
  late final c = Get.put(TransactionsController());

  @override
  String get analyticsScreenName => AnalyticsScreen.transactions;

  @override
  Widget build(BuildContext context) {
    return BackAdPopScope(
      buttonKey: ADLabelKey.btnTransactionsBack,
      child: Scaffold(
        backgroundColor: AppColors.whiteColor,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── App bar ──────────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        logBackClick();
                        ADService.showBackHomeButtonAd(
                          buttonKey: ADLabelKey.btnTransactionsBack,
                          onProceed: () => Get.back(),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.all(6.r),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20.r,
                          color: AppColors.blackColor,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Flexible(
                      child: CommonText.text(
                        title: AppStrings.transactions,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.blackColor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Balance card ─────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                child: _BalanceCard(controller: c),
              ),
              SizedBox(height: 16.h),

              // ── Filter tabs ──────────────────────────────────────
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 18.w),
                child: _FilterTabs(controller: c),
              ),
              SizedBox(height: 8.h),

              // ── List ─────────────────────────────────────────────
              // Swipe left/right between tabs; each page keeps its own
              // list and scroll position.
              Expanded(
                child: PageView(
                  controller: c.pageController,
                  onPageChanged: c.onPageChanged,
                  children: [
                    for (final f in TxnFilter.values)
                      _TxnTabPage(controller: c, filter: f),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _timeLabel(DateTime? d) {
  if (d == null) return '';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

class _BalanceCard extends StatelessWidget {
  final TransactionsController controller;

  const _BalanceCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(18.w, 16.h, 16.w, 16.h),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPink.withValues(alpha: 0.25),
            blurRadius: 18.r,
            offset: Offset(0, 8.h),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonText.text(
                  title: AppStrings.availableCredits,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  textColor: AppColors.whiteColor.withValues(alpha: 0.9),
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Image.asset(AppAssets.coin, width: 26.r, height: 26.r),
                    SizedBox(width: 8.w),
                    Obx(
                      () => CommonText.text(
                        title: '${controller.credits.value}',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        textColor: AppColors.whiteColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 52.r,
            height: 52.r,
            decoration: BoxDecoration(
              color: AppColors.whiteColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: 26.r,
              color: AppColors.whiteColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterTabs extends StatelessWidget {
  final TransactionsController controller;

  const _FilterTabs({required this.controller});

  String _label(TxnFilter f) {
    switch (f) {
      case TxnFilter.all:
        return AppStrings.txnAll;
      case TxnFilter.credit:
        return AppStrings.txnCredited;
      case TxnFilter.debit:
        return AppStrings.txnDebited;
    }
  }

  /// Live page position (0.0 … 2.0) — follows the finger while swiping.
  double _page() {
    final pc = controller.pageController;
    if (pc.hasClients && pc.position.haveDimensions) {
      return pc.page ?? controller.selected.value.index.toDouble();
    }
    return controller.selected.value.index.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final count = TxnFilter.values.length;
    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: AppColors.primaryPink.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9999.r),
      ),
      child: AnimatedBuilder(
        animation: controller.pageController,
        builder: (context, _) {
          final page = _page().clamp(0.0, (count - 1).toDouble());
          return Stack(
            children: [
              // Sliding white pill under the labels.
              Positioned.fill(
                child: Align(
                  alignment: AlignmentDirectional(
                    -1 + 2 * page / (count - 1),
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / count,
                    heightFactor: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.whiteColor,
                        borderRadius: BorderRadius.circular(9999.r),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.blackColor.withValues(alpha: 0.06),
                            blurRadius: 6.r,
                            offset: Offset(0, 2.h),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final f in TxnFilter.values)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => controller.selectFilter(f),
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 9.h),
                          child: Center(
                            // Label colour blends as the pill passes.
                            // Long labels (e.g. de "Gutgeschrieben") shrink
                            // to fit instead of wrapping.
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6.w),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: CommonText.text(
                                  title: _label(f),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  maxLines: 1,
                                  textColor: Color.lerp(
                                    AppColors.blackColor,
                                    AppColors.blackColor.withValues(alpha: 0.5),
                                    (page - f.index).abs().clamp(0.0, 1.0),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One tab's list (kept alive so swiping back keeps its scroll spot).
class _TxnTabPage extends StatefulWidget {
  final TransactionsController controller;
  final TxnFilter filter;

  const _TxnTabPage({required this.controller, required this.filter});

  @override
  State<_TxnTabPage> createState() => _TxnTabPageState();
}

class _TxnTabPageState extends State<_TxnTabPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = widget.controller;
    final f = widget.filter;

    return Obx(() {
      final s = c.tab(f);
      final items = s.items.toList();
      final loadingMore = s.isLoadingMore.value;
      final hasMore = s.hasMore;

      final Widget child;
      if (items.isEmpty && (s.isFirstLoading.value || !s.loadedOnce)) {
        child = s.hasError.value
            ? _StateView(
                key: const ValueKey('error'),
                icon: Icons.wifi_off_rounded,
                title: AppStrings.somethingWentWrong,
                buttonText: AppStrings.retry,
                onTap: () {
                  LogEventManager.logClick(
                    AnalyticsScreen.transactions,
                    'retry',
                    {'filter': f.name},
                  );
                  c.refreshTab(f);
                },
              )
            : const _ListSkeleton(key: ValueKey('skeleton'));
      } else {
        final rows = TransactionsScreen._buildRows(items);
        child = RefreshIndicator(
          key: const ValueKey('list'),
          color: AppColors.primaryPink,
          onRefresh: () => c.refreshTab(f),
          child: items.isEmpty
              ? ListView(
                  // Scrollable so pull-to-refresh still works.
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(height: 60.h),
                    _StateView(
                      icon: Icons.receipt_long_rounded,
                      title: AppStrings.txnEmptyTitle,
                      subtitle: AppStrings.txnEmptyDesc,
                    ),
                  ],
                )
              : ListView.builder(
                  controller: c.scrollFor(f),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 24.h),
                  itemCount: rows.length + 1,
                  itemBuilder: (context, i) {
                    if (i == rows.length) {
                      return _ListFooter(loading: loadingMore || hasMore);
                    }
                    final row = rows[i];
                    if (row is String) return _DateHeader(row);
                    return _TransactionTile(txn: row as CreditTransaction);
                  },
                ),
        );
      }

      // Soft fade from skeleton / error to the list.
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: child,
      );
    });
  }
}

class _DateHeader extends StatelessWidget {
  final String label;

  const _DateHeader(this.label);

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return SizedBox(height: 8.h);
    return Padding(
      padding: EdgeInsets.only(top: 14.h, bottom: 8.h, left: 2.w),
      child: CommonText.text(
        title: label,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        textColor: AppColors.blackColor.withValues(alpha: 0.5),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final CreditTransaction txn;

  const _TransactionTile({required this.txn});

  IconData get _icon {
    final t = txn.type.toLowerCase();
    if (t.contains('welcome') || t.contains('bonus') || t.contains('gift')) {
      return Icons.card_giftcard_rounded;
    }
    if (t.contains('refund')) return Icons.replay_rounded;
    if (t.contains('purchase') ||
        t.contains('subscription') ||
        t.contains('plan')) {
      return Icons.workspace_premium_rounded;
    }
    if (t.contains('reward') || t.contains('ad')) {
      return Icons.play_circle_outline_rounded;
    }
    // AI generation spend: magic wand.
    if (t.contains('generation')) return Icons.auto_fix_high_rounded;
    return txn.isCredit
        ? Icons.add_circle_outline_rounded
        : Icons.remove_circle_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final color = txn.isCredit ? AppColors.successColor : AppColors.errorColor;
    final time = _timeLabel(txn.createdAt);
    final balance = AppStrings.txnBalance('${txn.balanceAfter}');

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.reminderCardBg,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: AppColors.borderColor.withValues(alpha: 0.7),
          width: 1.w,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42.r,
            height: 42.r,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(_icon, size: 20.r, color: color),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommonText.text(
                  title: txn.title,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  textColor: AppColors.blackColor,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 4.h),
                CommonText.text(
                  title: time.isEmpty ? balance : '$time  •  $balance',
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  textColor: AppColors.blackColor.withValues(alpha: 0.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CommonText.text(
                title: '${txn.isCredit ? '+' : '-'}${txn.amount}',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                textColor: color,
              ),
              SizedBox(width: 4.w),
              Image.asset(AppAssets.coin, width: 16.r, height: 16.r),
            ],
          ),
        ],
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  final bool loading;

  const _ListFooter({required this.loading});

  @override
  Widget build(BuildContext context) {
    if (!loading) return SizedBox(height: 8.h);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Center(
        child: SizedBox(
          width: 22.r,
          height: 22.r,
          child: const CircularProgressIndicator(
            color: AppColors.primaryPink,
            strokeWidth: 2.4,
          ),
        ),
      ),
    );
  }
}

class _StateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? buttonText;
  final VoidCallback? onTap;

  const _StateView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.buttonText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 40.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.r,
              height: 72.r,
              decoration: BoxDecoration(
                color: AppColors.primaryPink.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32.r, color: AppColors.primaryPink),
            ),
            SizedBox(height: 14.h),
            CommonText.text(
              title: title,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              textColor: AppColors.blackColor,
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
            if (subtitle != null) ...[
              SizedBox(height: 6.h),
              CommonText.text(
                title: subtitle!,
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
                textColor: AppColors.blackColor.withValues(alpha: 0.55),
                textAlign: TextAlign.center,
                maxLines: 3,
              ),
            ],
            if (buttonText != null && onTap != null) ...[
              SizedBox(height: 16.h),
              GestureDetector(
                onTap: onTap,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 28.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(9999.r),
                  ),
                  child: CommonText.text(
                    title: buttonText!,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    textColor: AppColors.whiteColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shimmer rows while the first page loads.
class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(6.r),
      ),
    );

    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 0),
        itemCount: 7,
        itemBuilder: (_, _) => Padding(
          padding: EdgeInsets.only(bottom: 14.h),
          child: Row(
            children: [
              Container(
                width: 42.r,
                height: 42.r,
                decoration: const BoxDecoration(
                  color: AppColors.whiteColor,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(double.infinity, 12.h),
                    SizedBox(height: 8.h),
                    bar(120.w, 10.h),
                  ],
                ),
              ),
              SizedBox(width: 16.w),
              bar(36.w, 14.h),
            ],
          ),
        ),
      ),
    );
  }
}
