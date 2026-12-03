enum UpdateType {
  none,
  soft,
  force,
}

class AppUpdateConfig {
  final String minVersion;
  final String latestVersion;
  final bool isForceUpdate;
  final bool isSoftUpdate;
  final String updateUrl;
  final String title;
  final String message;

  const AppUpdateConfig({
    this.minVersion = '1.0.0',
    this.latestVersion = '1.0.0',
    this.isForceUpdate = false,
    this.isSoftUpdate = false,
    this.updateUrl = '',
    this.title = '',
    this.message = '',
  });

  /// RC / JSON may send bool, 1/0, or "true"/"false".
  static bool parseBoolFlag(dynamic value) {
    if (value == true || value == 1) return true;
    if (value == false || value == 0 || value == null) return false;
    final raw = value.toString().trim().toLowerCase();
    return raw == 'true' || raw == '1' || raw == 'yes';
  }

  factory AppUpdateConfig.fromJson(Map<String, dynamic> json) {
    // Supports both schemas:
    //   update_config → { force_update_required, min_app_version }
    //   android/ios_update_config → { is_force_update, min_version, ... }
    final minVersion = json['min_app_version']?.toString() ??
        json['min_version']?.toString() ??
        '1.0.0';
    final latestVersion = json['latest_version']?.toString() ??
        json['latest_app_version']?.toString() ??
        minVersion;
    final force = parseBoolFlag(json['force_update_required']) ||
        parseBoolFlag(json['is_force_update']);
    final soft = parseBoolFlag(json['is_soft_update']) ||
        parseBoolFlag(json['soft_update_required']);

    return AppUpdateConfig(
      minVersion: minVersion,
      latestVersion: latestVersion,
      isForceUpdate: force,
      isSoftUpdate: soft,
      updateUrl: json['update_url']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
    );
  }

  /// Optional changelog lines from Remote Config (`whats_new` / `whatsNew`).
  static List<String> whatsNewFromJson(Map<String, dynamic>? json) {
    if (json == null) return const [];
    final raw = json['whats_new'] ?? json['whatsNew'];
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Map<String, dynamic> toJson() => {
        'min_version': minVersion,
        'latest_version': latestVersion,
        'is_force_update': isForceUpdate,
        'is_soft_update': isSoftUpdate,
        'update_url': updateUrl,
        'title': title,
        'message': message,
      };
}

class AppUpdateInfo {
  final UpdateType updateType;
  final String currentVersion;
  final String minVersion;
  final String latestVersion;
  final String updateUrl;
  final String? customTitle;
  final String? customMessage;
  final List<String> whatsNew;

  const AppUpdateInfo({
    required this.updateType,
    required this.currentVersion,
    required this.minVersion,
    required this.latestVersion,
    required this.updateUrl,
    this.customTitle,
    this.customMessage,
    this.whatsNew = const [],
  });

  bool get isForceUpdate => updateType == UpdateType.force;
  bool get isSoftUpdate => updateType == UpdateType.soft;
  bool get hasUpdate => updateType != UpdateType.none;

  /// Badge / highlight version shown in the force-update dialog.
  String get displayVersion {
    final v = latestVersion.trim().isNotEmpty ? latestVersion : minVersion;
    if (v.isEmpty) return '1.0.0';
    return v.startsWith('v') || v.startsWith('V') ? v.substring(1) : v;
  }

  factory AppUpdateInfo.noUpdate({
    String currentVersion = '1.0.0',
    String minVersion = '1.0.0',
    String latestVersion = '1.0.0',
    String updateUrl = '',
  }) {
    return AppUpdateInfo(
      updateType: UpdateType.none,
      currentVersion: currentVersion,
      minVersion: minVersion,
      latestVersion: latestVersion,
      updateUrl: updateUrl,
    );
  }
}
