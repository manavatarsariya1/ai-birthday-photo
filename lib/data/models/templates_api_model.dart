class TemplatesApiResponse {
  final bool success;
  final String message;
  final List<TemplateCategoryModel> data;

  const TemplatesApiResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory TemplatesApiResponse.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'];
    return TemplatesApiResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      data: rawList is List
          ? rawList
                .whereType<Map<String, dynamic>>()
                .map(TemplateCategoryModel.fromJson)
                .toList()
          : [],
    );
  }
}

class TemplateCategoryModel {
  final String id;
  final String name;
  final List<TemplateItemModel> templates;
  int page;
  int totalPages;
  bool hasNextPage;

  TemplateCategoryModel({
    required this.id,
    required this.name,
    required this.templates,
    this.page = 1,
    this.totalPages = 1,
    this.hasNextPage = false,
  });

  factory TemplateCategoryModel.fromJson(Map<String, dynamic> json) {
    final rawTemplates = json['templates'];
    final pagination = json['pagination'] as Map<String, dynamic>?;
    final page = (pagination?['page'] as num?)?.toInt() ?? 1;
    final totalPages = (pagination?['totalPages'] as num?)?.toInt() ?? 1;
    final hasNextPage = pagination?['hasNextPage'] == true || page < totalPages;
    return TemplateCategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      templates: rawTemplates is List
          ? rawTemplates
                .whereType<Map<String, dynamic>>()
                .map(TemplateItemModel.fromJson)
                .toList()
          : [],
      page: page,
      totalPages: totalPages,
      hasNextPage: hasNextPage,
    );
  }
}

class TemplateItemModel {
  final String id;
  final String name;
  final String image;

  /// Still image of a video template (backend `thumbnail`), shown at once
  /// while the video loads. Empty for photos / when not sent.
  final String thumbnail;
  final int credits;
  final bool isPremium;
  final int imageCount;
  final List<String> imageGenders;
  final bool singleFace;

  /// Nullable for hot-reload / older cached instances safety.
  final String? tag;

  const TemplateItemModel({
    required this.id,
    required this.name,
    required this.image,
    this.thumbnail = '',
    this.credits = 1,
    this.isPremium = false,
    this.imageCount = 1,
    this.imageGenders = const ['any'],
    this.singleFace = true,
    this.tag,
  });

  String get tagText => tag?.trim() ?? '';

  factory TemplateItemModel.fromJson(Map<String, dynamic> json) {
    final rawTag = json['tag'];
    return TemplateItemModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      image: (json['video'] ?? json['image'])?.toString() ?? '',
      thumbnail:
          (json['thumbnail'] ?? json['thumbnailUrl'])?.toString().trim() ?? '',
      credits: (json['credits'] as num?)?.toInt() ?? 1,
      isPremium: json['isPremium'] == true,
      imageCount: (json['imageCount'] as num?)?.toInt() ?? 1,
      imageGenders: json['imageGenders'] is List
          ? (json['imageGenders'] as List).map((e) => e.toString()).toList()
          : const ['any'],
      singleFace: json['singleFace'] != false,
      tag: rawTag == null ? '' : rawTag.toString().trim(),
    );
  }
}
