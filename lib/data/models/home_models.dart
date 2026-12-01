import 'package:flutter/material.dart';

class CelebrationToolModel {
  final String id;
  final String title;
  final String subtitle;
  final String iconPath;
  final Color bgColor;
  final LinearGradient iconGradient;

  const CelebrationToolModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconPath,
    required this.bgColor,
    required this.iconGradient,
  });
}

class HomeDisplaySectionModel {
  final String id;
  final String title;
  final String categoryId;
  final List<TrendingTemplateModel> items;

  const HomeDisplaySectionModel({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.items,
  });
}

class TrendingTemplateModel {
  final String id;
  final String title;
  final String imagePath;
  final String type;

  const TrendingTemplateModel({
    required this.id,
    required this.title,
    required this.imagePath,
    this.type = 'photo',
  });
}

class UpcomingBirthdayModel {
  final String id;
  final String initials;
  final String title;
  final String subtitle;
  final Color avatarColor;
  final bool isToday;
  final String? photoPath;

  const UpcomingBirthdayModel({
    required this.id,
    required this.initials,
    required this.title,
    required this.subtitle,
    required this.avatarColor,
    this.isToday = false,
    this.photoPath,
  });
}
