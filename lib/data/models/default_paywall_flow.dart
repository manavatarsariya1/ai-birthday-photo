const String defaultPaywallFlowJson = '''
{
  "onboarding_flow": {
    "enabled": true,
    "paywall_type": "paywall1",
    "ads_on_close": false,
    "ad_type": "interstitial",
    "is_hard_paywall": false,
    "show_close_button": true,
    "close_button_delay_seconds": 2,
    "block_system_back": true,
    "open_special_offer_on_close": false,
    "special_offer_show_close_button": true,
    "special_offer_close_button_delay_seconds": 2,
    "on_close_redirect": "home"
  },
  "reopen_flow": {
    "enabled": true,
    "paywall_type": "paywall1",
    "ads_on_close": false,
    "ad_type": "interstitial",
    "is_hard_paywall": false,
    "show_close_button": true,
    "close_button_delay_seconds": 2,
    "block_system_back": true,
    "open_special_offer_on_close": false,
    "special_offer_show_close_button": true,
    "special_offer_close_button_delay_seconds": 2,
    "on_close_redirect": "home"
  },
  "inapp_flow": {
    "paywall_type": "paywall1",
    "ads_on_close": false,
    "ads_on_close_first_time": true,
    "ad_type": "interstitial",
    "is_hard_paywall": false,
    "show_close_button": true,
    "close_button_delay_seconds": 2,
    "block_system_back": false,
    "open_special_offer_on_close": false,
    "special_offer_show_close_button": true,
    "special_offer_close_button_delay_seconds": 2
  }
}
''';
