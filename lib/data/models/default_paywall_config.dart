/// In-app fallback for `organic/meta/marketing_paywall_config_v1_0_1`.
const String defaultPaywallConfigJson = r'''
{
  "paywall_id": "paywall1",
  "screen_title": "Unlock Your Birthday Magic",
  "screen_subtitle": "Create stunning AI birthday photos, videos and personalized wishes",
  "restore_text": "Restore",
  "terms_text": "Terms of Use",
  "privacy_text": "Privacy Policy",
  "cta_button_text": "Continue",
  "footer_text": "Auto Renewable, Cancel Anytime",
  "default_selected_plan": "yearly",
  "plan_order": ["yearly", "monthly", "weekly"],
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
      "plan_subtitle": "1200 Credits",
      "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
      "intro_plan_subtitle": "Try for {intro_price}, then {price}",
      "pricing_subtext": "/Year",
      "footer_text": "Cancel anytime. Billed yearly.",
      "show_badge": true,
      "badge_text": "50% Off",
      "cta_button_text": "Continue",
      "display_price": "$29.99"
    },
    {
      "plan_id": "monthly",
      "plan_title": "Monthly",
      "plan_subtitle": "600 Credits",
      "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
      "intro_plan_subtitle": "Try for {intro_price}, then {price}",
      "pricing_subtext": "/month",
      "footer_text": "Cancel anytime. Billed monthly.",
      "show_badge": true,
      "badge_text": "30% Off",
      "cta_button_text": "Continue",
      "display_price": "$9.99"
    },
    {
      "plan_id": "weekly",
      "plan_title": "Weekly",
      "plan_subtitle": "200 Credits",
      "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
      "intro_plan_subtitle": "Try for {intro_price}, then {price}",
      "pricing_subtext": "/Week",
      "footer_text": "Cancel anytime. Billed weekly.",
      "show_badge": false,
      "badge_text": "",
      "cta_button_text": "Continue",
      "display_price": "$4.99"
    }
  ],
  "view_all": {
    "enabled": true,
    "button_text": "View all plans",
    "sheet_title": "Unlock Your Birthday Magic",
    "sheet_subtitle": "Choose the plan that fits you best",
    "default_selected_plan": "yearly",
    "restore_text": "Restore Purchase",
    "terms_text": "Terms of Use",
    "privacy_text": "Privacy Policy",
    "close_text": "Close",
    "plan_order": ["weekly", "monthly", "yearly"],
    "view_all_plans": [
      {
        "plan_id": "weekly",
        "plan_title": "Weekly Plan",
        "plan_subtitle": "200 Credits",
        "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
        "intro_plan_subtitle": "Try for {intro_price}, then {price}",
        "pricing_subtext": "/Week",
        "footer_text": "Cancel anytime. Billed weekly.",
        "show_badge": false,
        "badge_text": "",
        "cta_button_text": "Continue",
        "display_price": "$4.99"
      },
      {
        "plan_id": "monthly",
        "plan_title": "Monthly Plan",
        "plan_subtitle": "600 Credits",
        "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
        "intro_plan_subtitle": "Try for {intro_price}, then {price}",
        "pricing_subtext": "/month",
        "footer_text": "Cancel anytime. Billed monthly.",
        "show_badge": true,
        "badge_text": "30% Off",
        "cta_button_text": "Continue",
        "display_price": "$9.99"
      },
      {
        "plan_id": "yearly",
        "plan_title": "Yearly Plan",
        "plan_subtitle": "1200 Credits",
        "trial_plan_subtitle": "TRIAL {trial_days} DAYS",
        "intro_plan_subtitle": "Try for {intro_price}, then {price}",
        "pricing_subtext": "/Year",
        "footer_text": "Cancel anytime. Billed yearly.",
        "show_badge": true,
        "badge_text": "50% Off",
        "cta_button_text": "Continue",
        "display_price": "$29.99"
      }
    ]
  }
}
''';
