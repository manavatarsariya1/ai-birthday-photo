/// In-app fallback for the Remote Config keys `*_paywall_config_v1_0_1`.
///
/// Used ONLY when Remote Config has no usable value for the key. English
/// only (not translated). Which plans show, their order and their prices
/// come from the RevenueCat offering served for `placement_id` (and
/// `view_all.placement_id` for the "View all" sheet). `plans` /
/// `view_all_plans` only give text for a plan, matched by `plan_id`
/// (product id, package id, or `weekly` / `monthly` / `yearly`).
const String defaultPaywallConfigJson = r'''
{
  "paywall_id": "paywall1",
  "placement_id": "paywall1_placement",
  "screen_title": "Unlock Your Birthday Magic",
  "screen_subtitle": "Create stunning AI birthday photos, videos and personalized wishes",
  "restore_text": "Restore",
  "terms_text": "Terms of Use",
  "privacy_text": "Privacy Policy",
  "cta_button_text": "Continue",
  "footer_text": "Auto Renewable, Cancel Anytime",
  "default_selected_plan": "yearly",
  "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
  "intro_plan_subtitle": "Try for {intro_price}, then {price}",
  "trial_cta_button_text": "",
  "intro_cta_button_text": "",
  "benefits": [
    "Creative Birthday & Anniversary Photos",
    "Access Premium Templates",
    "Generate Cinematic Birthday Videos",
    "Get More AI Generation Credits"
  ],
  "carousel": [
    { "title": "Birthday Image", "is_video": false },
    { "title": "Birthday Video", "is_video": true },
    { "title": "Birthday Caption", "is_video": false },
    { "title": "Anniversary Moment", "is_video": false }
  ],
  "plans": [
    {
      "plan_id": "yearly",
      "plan_title": "Yearly",
      "credits": "1200 Credits",
      "intro_credits": "600 Credits",
      "trial_credits": "100 Credits",
      "plan_subtitle": "Best value – celebrate every special day all year",
      "pricing_subtext": "/Year",
      "intro_pricing_subtext": "/1st year",
      "trial_pricing_subtext": "/year after trial",
      "footer_text": "Cancel anytime. Billed yearly.",
      "show_badge": true,
      "badge_text": "50% Off"
    },
    {
      "plan_id": "monthly",
      "plan_title": "Monthly",
      "credits": "600 Credits",
      "intro_credits": "300 Credits",
      "trial_credits": "50 Credits",
      "plan_subtitle": "Perfect for regular birthday & anniversary creations",
      "pricing_subtext": "/month",
      "intro_pricing_subtext": "/1st month",
      "trial_pricing_subtext": "/month after trial",
      "footer_text": "Cancel anytime. Billed monthly.",
      "show_badge": true,
      "badge_text": "30% Off"
    },
    {
      "plan_id": "weekly",
      "plan_title": "Weekly",
      "credits": "200 Credits",
      "intro_credits": "100 Credits",
      "trial_credits": "20 Credits",
      "plan_subtitle": "Great for a quick celebration this week",
      "pricing_subtext": "/Week",
      "intro_pricing_subtext": "/1st week",
      "trial_pricing_subtext": "/week after trial",
      "footer_text": "Cancel anytime. Billed weekly.",
      "show_badge": false,
      "badge_text": ""
    }
  ],
  "view_all": {
    "enabled": true,
    "placement_id": "paywall1_viewall_placement",
    "button_text": "View all plans",
    "sheet_title": "Unlock Your Birthday Magic",
    "sheet_subtitle": "Choose the plan that fits you best",
    "default_selected_plan": "yearly",
    "restore_text": "Restore Purchase",
    "terms_text": "Terms of Use",
    "privacy_text": "Privacy Policy",
    "close_text": "Close",
    "view_all_plans": [
      {
        "plan_id": "weekly",
        "plan_title": "Weekly Plan",
        "credits": "200 Credits",
        "intro_credits": "100 Credits",
        "trial_credits": "20 Credits",
        "plan_subtitle": "Great for a quick celebration this week",
        "pricing_subtext": "/Week",
        "intro_pricing_subtext": "/1st week",
        "trial_pricing_subtext": "/week after trial",
        "footer_text": "Cancel anytime. Billed weekly.",
        "show_badge": false,
        "badge_text": ""
      },
      {
        "plan_id": "monthly",
        "plan_title": "Monthly Plan",
        "credits": "600 Credits",
        "intro_credits": "300 Credits",
        "trial_credits": "50 Credits",
        "plan_subtitle": "Perfect for regular birthday & anniversary creations",
        "pricing_subtext": "/month",
        "intro_pricing_subtext": "/1st month",
        "trial_pricing_subtext": "/month after trial",
        "footer_text": "Cancel anytime. Billed monthly.",
        "show_badge": true,
        "badge_text": "30% Off"
      },
      {
        "plan_id": "yearly",
        "plan_title": "Yearly Plan",
        "credits": "1200 Credits",
        "intro_credits": "600 Credits",
        "trial_credits": "100 Credits",
        "plan_subtitle": "Best value – celebrate every special day all year",
        "pricing_subtext": "/Year",
        "intro_pricing_subtext": "/1st year",
        "trial_pricing_subtext": "/year after trial",
        "footer_text": "Cancel anytime. Billed yearly.",
        "show_badge": true,
        "badge_text": "50% Off"
      }
    ]
  }
}
''';

/// In-app fallback for the coin paywall keys `*_coin_paywall_config_v1_0_1`
/// (subscribed users buying extra coins). Used ONLY when Remote Config has
/// no usable value. The coin packs, their order and prices come from the
/// RevenueCat offering served for `placement_id`; `plans` only gives text
/// for a pack, matched by `plan_id` (or the same coin count).
const String defaultCoinPaywallConfigJson = r'''
{
  "paywall_id": "coin_paywall1",
  "placement_id": "coin_placement",
  "screen_title": "Get More Coins",
  "screen_subtitle": "Top up your coins and keep creating birthday magic",
  "restore_text": "",
  "terms_text": "Terms of Use",
  "privacy_text": "Privacy Policy",
  "cta_button_text": "Buy Now",
  "footer_text": "One-time purchase. Coins never expire.",
  "default_selected_plan": "coins_500",
  "carousel": [
    { "title": "Birthday Image", "is_video": false },
    { "title": "Birthday Video", "is_video": true },
    { "title": "Birthday Caption", "is_video": false },
    { "title": "Anniversary Moment", "is_video": false }
  ],
  "plans": [
    {
      "plan_id": "coins_100",
      "plan_title": "Starter Pack",
      "credits": "100 Coins",
      "plan_subtitle": "A quick top-up for your next few creations",
      "coins": 100,
      "show_badge": false,
      "badge_text": ""
    },
    {
      "plan_id": "coins_500",
      "plan_title": "Popular Pack",
      "credits": "500 Coins",
      "plan_subtitle": "Plenty of coins for photos, videos and cards",
      "coins": 500,
      "show_badge": true,
      "badge_text": "Most Popular"
    },
    {
      "plan_id": "coins_1000",
      "plan_title": "Mega Pack",
      "credits": "1000 Coins",
      "plan_subtitle": "Best value for nonstop celebrations",
      "coins": 1000,
      "show_badge": true,
      "badge_text": "Best Value"
    }
  ]
}
''';
