import 'package:get/get.dart';

import '../../utils/reminder_l10n.dart';

class CreationItemModel {
  final String id;
  final String path;
  final String type; // 'photo', 'video', 'card'
  final DateTime createdAt;

  /// Made in the anniversary flow (stays in the Photo tab; only the share
  /// message differs). Older saved items have no flag → false.
  final bool isAnniversary;

  const CreationItemModel({
    required this.id,
    required this.path,
    required this.type,
    required this.createdAt,
    this.isAnniversary = false,
  });

  String get sectionLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDay = DateTime(createdAt.year, createdAt.month, createdAt.day);
    if (itemDay == today) return 'sectionToday'.tr;
    return '${createdAt.day} ${ReminderL10n.shortMonthName(createdAt.month).toUpperCase()}';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'path': path,
    'type': type,
    'createdAt': createdAt.toIso8601String(),
    if (isAnniversary) 'isAnniversary': true,
  };

  factory CreationItemModel.fromJson(Map<String, dynamic> json) {
    return CreationItemModel(
      id: json['id']?.toString() ?? '',
      path: json['path']?.toString() ?? '',
      type: json['type']?.toString() ?? 'photo',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isAnniversary: json['isAnniversary'] == true,
    );
  }
}
