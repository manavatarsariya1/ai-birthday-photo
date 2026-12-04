/// One row from `GET credits/transactions/my`.
class CreditTransaction {
  final String id;
  final String title;

  /// Backend reason, e.g. `generation_deduct`, `welcome_bonus`.
  final String type;

  /// `credit` (added) or `debit` (spent).
  final String entryType;
  final int amount;
  final int balanceBefore;
  final int balanceAfter;
  final DateTime? createdAt;

  const CreditTransaction({
    required this.id,
    required this.title,
    required this.type,
    required this.entryType,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    this.createdAt,
  });

  bool get isCredit => entryType.toLowerCase() == 'credit';

  factory CreditTransaction.fromJson(Map<String, dynamic> json) {
    int toInt(dynamic v) =>
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;
    return CreditTransaction(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      entryType: json['entryType']?.toString() ?? '',
      amount: toInt(json['amount']).abs(),
      balanceBefore: toInt(json['balanceBefore']),
      balanceAfter: toInt(json['balanceAfter']),
      createdAt: DateTime.tryParse(
        json['createdAt']?.toString() ?? '',
      )?.toLocal(),
    );
  }
}

/// One page of transactions plus the current balance.
class CreditTransactionPage {
  final int credits;
  final List<CreditTransaction> items;
  final int page;
  final int totalPages;
  final int total;

  const CreditTransactionPage({
    required this.credits,
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  factory CreditTransactionPage.fromJson(Map<String, dynamic> data) {
    int toInt(dynamic v, int fallback) =>
        v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? fallback;
    final rawItems = data['items'];
    final items = <CreditTransaction>[];
    if (rawItems is List) {
      for (final e in rawItems) {
        if (e is Map) {
          items.add(CreditTransaction.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    final pg = data['pagination'] is Map
        ? Map<String, dynamic>.from(data['pagination'] as Map)
        : const <String, dynamic>{};
    return CreditTransactionPage(
      credits: toInt(data['credits'], 0),
      items: items,
      page: toInt(pg['page'], 1),
      totalPages: toInt(pg['totalPages'], 1),
      total: toInt(pg['total'], items.length),
    );
  }
}
