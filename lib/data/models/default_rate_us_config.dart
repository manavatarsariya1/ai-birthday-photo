/// In-app fallback for Firebase Remote Config root key `rate_us_config`.
const String defaultRateUsConfigJson = r'''
{
  "enabled": true,
  "session_trigger_counts_show": true,
  "session_trigger_counts": [3, 6],
  "session_repeat_interval": 3,
  "save_trigger_counts_show": true,
  "save_trigger_counts": [3, 6],
  "save_repeat_interval": 3,
  "like_photo_show": true,
  "generation_trigger_counts_show": true,
  "generation_trigger_counts": [2, 5],
  "generation_repeat_interval": 5,
  "show_on_result_delay_ms": 2000,
  "high_rating_threshold": 4,
  "high_rating_action": "store",
  "low_rating_action": "feedback",
  "repeat_after_high_rating": false,
  "repeat_after_low_rating": true,
  "show_on_home_delay_ms": 3000
}
''';
