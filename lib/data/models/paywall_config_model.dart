import '../../constant/app_assets.dart';
import 'paywall_plan_model.dart';

class PaywallPlanConfig {
  final String planId;
  final String planTitle;
  /// Line above the Continue button for the selected plan (a trial / intro
  /// plan uses [trialPlanSubtitle] / [introPlanSubtitle] instead).
  final String planSubtitle;
  final String trialPlanSubtitle;
  final String introPlanSubtitle;
  final String pricingSubtext;

  /// Text next to the price while the store gives this plan a free trial /
  /// an intro price. Empty → [pricingSubtext] is shown.
  final String trialPricingSubtext;
  final String introPricingSubtext;

  /// Line under "View all plans" (or under Continue when there is none).
  final String footerText;

  /// Credits line on the plan card, above the badge. Empty → not shown.
  final String credits;

  /// Card credits while the store gives this plan a free trial / an intro
  /// price. Empty → [credits] is shown.
  final String trialCredits;
  final String introCredits;
  final bool showBadge;
  final String badgeText;
  final String ctaButtonText;
  final String introCtaButtonText;
  final String trialCtaButtonText;

  /// Optional fallback until RevenueCat product IDs are live.
  final String displayPrice;

  /// Coin paywall only: coins this pack gives (analytics / display).
  final int coins;

  const PaywallPlanConfig({
    required this.planId,
    required this.planTitle,
    this.planSubtitle = '',
    this.trialPlanSubtitle = '',
    this.introPlanSubtitle = '',
    this.pricingSubtext = '',
    this.trialPricingSubtext = '',
    this.introPricingSubtext = '',
    this.footerText = '',
    this.credits = '',
    this.trialCredits = '',
    this.introCredits = '',
    this.showBadge = false,
    this.badgeText = '',
    this.ctaButtonText = '',
    this.introCtaButtonText = '',
    this.trialCtaButtonText = '',
    this.displayPrice = '',
    this.coins = 0,
  });

  factory PaywallPlanConfig.fromJson(Map<String, dynamic> json) {
    return PaywallPlanConfig(
      planId: json['plan_id']?.toString() ?? '',
      planTitle: json['plan_title']?.toString() ?? '',
      planSubtitle: json['plan_subtitle']?.toString() ?? '',
      trialPlanSubtitle: json['trial_plan_subtitle']?.toString() ?? '',
      introPlanSubtitle: json['intro_plan_subtitle']?.toString() ?? '',
      pricingSubtext: json['pricing_subtext']?.toString() ?? '',
      trialPricingSubtext: json['trial_pricing_subtext']?.toString() ?? '',
      introPricingSubtext: json['intro_pricing_subtext']?.toString() ?? '',
      footerText: json['footer_text']?.toString() ?? '',
      credits: json['credits']?.toString() ?? '',
      trialCredits: json['trial_credits']?.toString() ?? '',
      introCredits: json['intro_credits']?.toString() ?? '',
      showBadge:
          json['show_badge'] == true ||
          json['show_badge']?.toString().toLowerCase() == 'true',
      badgeText: json['badge_text']?.toString() ?? '',
      ctaButtonText: json['cta_button_text']?.toString() ?? '',
      introCtaButtonText: json['intro_cta_button_text']?.toString() ?? '',
      trialCtaButtonText: json['trial_cta_button_text']?.toString() ?? '',
      displayPrice:
          json['display_price']?.toString() ?? json['price']?.toString() ?? '',
      coins: json['coins'] is num
          ? (json['coins'] as num).toInt()
          : int.tryParse(json['coins']?.toString() ?? '') ?? 0,
    );
  }

  PaywallPlanModel toUiPlan({String fallbackPrice = ''}) {
    // Price must come from RevenueCat via PaywallOfferText — keep empty here.
    return PaywallPlanModel(
      id: planId,
      title: planTitle,
      price: '',
      period: pricingSubtext,
      credits: credits,
      discountBadge: showBadge && badgeText.trim().isNotEmpty
          ? badgeText
          : null,
    );
  }
}

class PaywallCarouselConfig {
  final String title;
  final bool isVideo;
  final String? imagePath;

  const PaywallCarouselConfig({
    required this.title,
    this.isVideo = false,
    this.imagePath,
  });

  factory PaywallCarouselConfig.fromJson(Map<String, dynamic> json) {
    return PaywallCarouselConfig(
      title: json['title']?.toString() ?? '',
      isVideo:
          json['is_video'] == true ||
          json['is_video']?.toString().toLowerCase() == 'true',
      imagePath: json['image_path']?.toString(),
    );
  }
}

/// `plans` / `view_all_plans` → plan text keyed by `plan_id`. Only the
/// keys present in the JSON are kept, so a missing field still gets the
/// RevenueCat-based default. Which plans show, their order and their price
/// never come from here.
Map<String, Map<String, dynamic>> parsePlanTexts(dynamic raw) {
  final out = <String, Map<String, dynamic>>{};
  if (raw is! List) return out;
  for (final item in raw) {
    if (item is! Map) continue;
    final map = Map<String, dynamic>.from(item);
    final id = map['plan_id']?.toString().trim() ?? '';
    if (id.isEmpty) continue;
    map.remove('plan_id');
    out[id] = map;
  }
  return out;
}

/// "View all plans" sheet. Its plans (and their order / prices) come from
/// the RevenueCat offering served for [placementId]; [planTexts] only
/// supplies their text.
class PaywallViewAllConfig {
  final bool enabled;
  final String placementId;

  /// Preferred selected plan (`plan_id`), used when it is in the offering.
  final String defaultSelectedPlan;

  /// `view_all_plans` text keyed by `plan_id`.
  final Map<String, Map<String, dynamic>> planTexts;
  final String buttonText;
  final String sheetTitle;
  final String sheetSubtitle;
  final String restoreText;
  final String termsText;
  final String privacyText;
  final String closeText;

  const PaywallViewAllConfig({
    this.enabled = false,
    this.placementId = '',
    this.defaultSelectedPlan = '',
    this.planTexts = const {},
    this.buttonText = '',
    this.sheetTitle = '',
    this.sheetSubtitle = '',
    this.restoreText = '',
    this.termsText = '',
    this.privacyText = '',
    this.closeText = '',
  });

  factory PaywallViewAllConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PaywallViewAllConfig();
    String str(String key) => json[key]?.toString().trim() ?? '';
    return PaywallViewAllConfig(
      enabled:
          json['enabled'] == true ||
          json['enabled']?.toString().toLowerCase() == 'true',
      placementId: str('placement_id'),
      defaultSelectedPlan: str('default_selected_plan'),
      planTexts: parsePlanTexts(json['view_all_plans'] ?? json['plans']),
      buttonText: str('button_text'),
      sheetTitle: str('sheet_title'),
      sheetSubtitle: str('sheet_subtitle'),
      restoreText: str('restore_text'),
      termsText: str('terms_text'),
      privacyText: str('privacy_text'),
      closeText: str('close_text'),
    );
  }
}

/// Paywall screen content from Remote Config.
///
/// Which plans show, their order and their prices come from the RevenueCat
/// offering served for [placementId] (Targeting). This JSON holds the
/// screen text, plan text keyed by `plan_id` ([planTexts]) and the
/// preferred selected plan.
class PaywallConfig {
  final String paywallId;

  /// RevenueCat placement id (e.g. `paywall1_placement`, `coin_placement`).
  final String placementId;

  /// Preferred selected plan (`plan_id`), used when it is in the offering.
  final String defaultSelectedPlan;

  /// `plans` text keyed by `plan_id`.
  final Map<String, Map<String, dynamic>> planTexts;
  final String screenTitle;
  final String screenSubtitle;
  final String restoreText;
  final String termsText;
  final String privacyText;
  final String ctaButtonText;
  final String footerText;

  /// Plan text templates (tokens: {price}, {intro_price}, {trial_text},
  /// {trial_days}). A plan can override them via RevenueCat offering
  /// metadata.
  final String trialPlanSubtitle;
  final String introPlanSubtitle;
  final String trialCtaButtonText;
  final String introCtaButtonText;
  final List<String> benefits;
  final List<PaywallCarouselConfig> carousel;
  final PaywallViewAllConfig viewAll;

  /// Content comes from Remote Config; when RC has no value the in-app
  /// fallback JSON is parsed instead (see default_paywall_config.dart).
  /// Anything still missing stays empty and the paywall hides that part.
  const PaywallConfig({
    this.paywallId = '',
    this.placementId = '',
    this.defaultSelectedPlan = '',
    this.planTexts = const {},
    this.screenTitle = '',
    this.screenSubtitle = '',
    this.restoreText = '',
    this.termsText = '',
    this.privacyText = '',
    this.ctaButtonText = '',
    this.footerText = '',
    this.trialPlanSubtitle = '',
    this.introPlanSubtitle = '',
    this.trialCtaButtonText = '',
    this.introCtaButtonText = '',
    this.benefits = const [],
    this.carousel = const [],
    this.viewAll = const PaywallViewAllConfig(),
  });

  factory PaywallConfig.fromJson(Map<String, dynamic> json) {
    final carouselRaw = json['carousel'];
    final carousel = <PaywallCarouselConfig>[];
    if (carouselRaw is List) {
      for (final item in carouselRaw) {
        if (item is Map<String, dynamic>) {
          carousel.add(PaywallCarouselConfig.fromJson(item));
        } else if (item is Map) {
          carousel.add(
            PaywallCarouselConfig.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final benefitsRaw = json['benefits'];
    final benefits = benefitsRaw is List
        ? benefitsRaw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : <String>[];

    final viewAllRaw = json['view_all'];
    final viewAll = viewAllRaw is Map<String, dynamic>
        ? PaywallViewAllConfig.fromJson(viewAllRaw)
        : viewAllRaw is Map
        ? PaywallViewAllConfig.fromJson(Map<String, dynamic>.from(viewAllRaw))
        : const PaywallViewAllConfig();

    String str(String key) => json[key]?.toString().trim() ?? '';

    return PaywallConfig(
      paywallId: str('paywall_id'),
      placementId: str('placement_id'),
      defaultSelectedPlan: str('default_selected_plan'),
      planTexts: parsePlanTexts(json['plans']),
      screenTitle: str('screen_title'),
      screenSubtitle: str('screen_subtitle'),
      restoreText: str('restore_text'),
      termsText: str('terms_text'),
      privacyText: str('privacy_text'),
      ctaButtonText: str('cta_button_text'),
      footerText: str('footer_text'),
      trialPlanSubtitle: str('trial_plan_subtitle'),
      introPlanSubtitle: str('intro_plan_subtitle'),
      trialCtaButtonText: str('trial_cta_button_text'),
      introCtaButtonText: str('intro_cta_button_text'),
      benefits: benefits,
      carousel: carousel,
      viewAll: viewAll,
    );
  }

  List<PaywallCarouselModel> toCarouselUiModels() {
    const fallbackImages = [
      AppAssets.paywallCarousel1,
      AppAssets.paywallCarousel2,
      AppAssets.paywallCarousel3,
      AppAssets.paywallCarousel4,
    ];
    return List.generate(carousel.length, (i) {
      final item = carousel[i];
      final path = (item.imagePath != null && item.imagePath!.isNotEmpty)
          ? item.imagePath!
          : fallbackImages[i % fallbackImages.length];
      return PaywallCarouselModel(
        imagePath: path,
        title: item.title,
        isVideo: item.isVideo,
      );
    });
  }
}
