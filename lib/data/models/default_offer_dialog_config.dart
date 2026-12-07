/// In-app fallback for the Remote Config keys `*_offer_dialog_config_v1_0_1`.
///
/// Used ONLY when Remote Config has no usable value for the key. English
/// only (not translated). It has no prices on purpose (no
/// `original_price_text` / `discount_price_text`): prices come from
/// RevenueCat, and a missing price stays blank.
const String defaultOfferDialogConfigJson = r'''
{
  "plan_id": "yearly",
  "header_badge_text": "SPECIAL OFFER FOR YOU",
  "title": "Limited Time Offer",
  "title_highlight": "Limited",
  "title_suffix": " Time Offer",
  "subtitle": "Unlock premium birthday image & video at a special discount",
  "discount_badge_text": "50% OFF",
  "plan_title": "Yearly Access",
  "plan_subtitle": "All premium birthday features unlocked",
  "offer_highlight_text": "Special intro offer",
  "intro_offer_highlight_text": "Try for only {intro_price}",
  "trial_offer_highlight_text": "{trial_text}",
  "timer_prefix_text": "Offer ends in ",
  "timer_duration_seconds": 3600,
  "old_price_label": "Old Price",
  "discount_price_label": "Discount Price",
  "price_subtext": "/year",
  "intro_price_subtext": "/ first year",
  "trial_price_subtext": "then {price}/year",
  "cta_button_text": "Claim Discount Now",
  "intro_cta_button_text": "Claim Offer for {intro_price}",
  "trial_cta_button_text": "Start {trial_text} & Continue",
  "terms_subtext": "Then {price}/year. Auto-renews. Cancel anytime.",
  "dismiss_text": "Maybe Later",
  "features": [
    "More AI\nGenerations",
    "Birthday\nVideos",
    "Premium\nTemplates",
    "Ad-Free\nExperience"
  ]
}
''';
