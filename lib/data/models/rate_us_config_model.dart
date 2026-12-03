class RateUsConfig {
  final bool enabled;
  final bool sessionTriggerCountsShow;
  final List<int> sessionTriggerCounts;
  final int sessionRepeatInterval;
  final bool saveTriggerCountsShow;
  final List<int> saveTriggerCounts;
  final int saveRepeatInterval;
  final bool likePhotoShow;
  final int highRatingThreshold;
  final String highRatingAction;
  final String lowRatingAction;
  final bool repeatAfterHighRating;
  final bool repeatAfterLowRating;
  final int showOnHomeDelayMs;

  const RateUsConfig({
    this.enabled = true,
    this.sessionTriggerCountsShow = true,
    this.sessionTriggerCounts = const [3, 6],
    this.sessionRepeatInterval = 3,
    this.saveTriggerCountsShow = true,
    this.saveTriggerCounts = const [3, 6],
    this.saveRepeatInterval = 3,
    this.likePhotoShow = true,
    this.highRatingThreshold = 4,
    this.highRatingAction = 'store',
    this.lowRatingAction = 'feedback',
    this.repeatAfterHighRating = false,
    this.repeatAfterLowRating = true,
    this.showOnHomeDelayMs = 3000,
  });

  factory RateUsConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const RateUsConfig();

    bool flag(dynamic v, [bool fallback = false]) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      final raw = v?.toString().trim().toLowerCase();
      if (raw == null || raw.isEmpty) return fallback;
      if (raw == 'true' || raw == '1' || raw == 'yes') return true;
      if (raw == 'false' || raw == '0' || raw == 'no') return false;
      return fallback;
    }

    int number(dynamic v, [int fallback = 0]) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      return int.tryParse(v?.toString() ?? '') ?? fallback;
    }

    List<int> intList(dynamic v, List<int> fallback) {
      if (v is! List) return fallback;
      final parsed = <int>[];
      for (final item in v) {
        final n = number(item, -1);
        if (n > 0) parsed.add(n);
      }
      parsed.sort();
      return parsed.isEmpty ? fallback : parsed;
    }

    String action(dynamic v, String fallback) {
      final raw = v?.toString().trim().toLowerCase();
      if (raw == null || raw.isEmpty) return fallback;
      return raw;
    }

    return RateUsConfig(
      enabled: flag(json['enabled'], true),
      sessionTriggerCountsShow: flag(
        json['session_trigger_counts_show'] ??
            json['sessionTriggerCountsShow'],
        true,
      ),
      sessionTriggerCounts: intList(
        json['session_trigger_counts'] ?? json['sessionTriggerCounts'],
        const [3, 6],
      ),
      sessionRepeatInterval: number(
        json['session_repeat_interval'] ?? json['sessionRepeatInterval'],
        3,
      ).clamp(0, 1000),
      saveTriggerCountsShow: flag(
        json['save_trigger_counts_show'] ?? json['saveTriggerCountsShow'],
        true,
      ),
      saveTriggerCounts: intList(
        json['save_trigger_counts'] ?? json['saveTriggerCounts'],
        const [3, 6],
      ),
      saveRepeatInterval: number(
        json['save_repeat_interval'] ?? json['saveRepeatInterval'],
        3,
      ).clamp(0, 1000),
      likePhotoShow: flag(
        json['like_photo_show'] ?? json['likePhotoShow'],
        true,
      ),
      highRatingThreshold: number(
        json['high_rating_threshold'] ?? json['highRatingThreshold'],
        4,
      ).clamp(1, 5),
      highRatingAction: action(
        json['high_rating_action'] ?? json['highRatingAction'],
        'store',
      ),
      lowRatingAction: action(
        json['low_rating_action'] ?? json['lowRatingAction'],
        'feedback',
      ),
      repeatAfterHighRating: flag(
        json['repeat_after_high_rating'] ?? json['repeatAfterHighRating'],
        false,
      ),
      repeatAfterLowRating: flag(
        json['repeat_after_low_rating'] ?? json['repeatAfterLowRating'],
        true,
      ),
      showOnHomeDelayMs: number(
        json['show_on_home_delay_ms'] ?? json['showOnHomeDelayMs'],
        3000,
      ).clamp(0, 60000),
    );
  }

  /// Whether [count] matches fixed triggers or post-trigger interval.
  static bool matchesCount({
    required int count,
    required List<int> triggers,
    required int repeatInterval,
  }) {
    if (count <= 0) return false;
    if (triggers.contains(count)) return true;
    if (triggers.isEmpty || repeatInterval <= 0) return false;
    final last = triggers.last;
    if (count <= last) return false;
    return (count - last) % repeatInterval == 0;
  }
}
