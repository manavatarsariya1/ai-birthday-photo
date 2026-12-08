import '../../constant/app_assets.dart';
import 'paywall_plan_model.dart';

class PaywallPlanConfig {
  final String planId;
  final String planTitle;
  final String planSubtitle;
  final String trialPlanSubtitle;
  final String introPlanSubtitle;
  final String pricingSubtext;
  final String footerText;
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
    this.footerText = '',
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
      footerText: json['footer_text']?.toString() ?? '',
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
      credits: planSubtitle,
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

class PaywallViewAllConfig {
  final bool enabled;
  final String buttonText;
  final String sheetTitle;
  final String sheetSubtitle;
  final String defaultSelectedPlan;
  final String restoreText;
  final String termsText;
  final String privacyText;
  final String closeText;
  final List<String> planOrder;
  final List<PaywallPlanConfig> plans;

  const PaywallViewAllConfig({
    this.enabled = false,
    this.buttonText = '',
    this.sheetTitle = '',
    this.sheetSubtitle = '',
    this.defaultSelectedPlan = '',
    this.restoreText = '',
    this.termsText = '',
    this.privacyText = '',
    this.closeText = '',
    this.planOrder = const [],
    this.plans = const [],
  });

  factory PaywallViewAllConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PaywallViewAllConfig();
    final plansRaw = json['view_all_plans'];
    final plans = <PaywallPlanConfig>[];
    if (plansRaw is List) {
      for (final item in plansRaw) {
        if (item is Map<String, dynamic>) {
          plans.add(PaywallPlanConfig.fromJson(item));
        } else if (item is Map) {
          plans.add(
            PaywallPlanConfig.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }
    final orderRaw = json['plan_order'];
    final order = orderRaw is List
        ? orderRaw.map((e) => e.toString()).toList()
        : plans.map((p) => p.planId).toList();

    return PaywallViewAllConfig(
      enabled:
          json['enabled'] == true ||
          json['enabled']?.toString().toLowerCase() == 'true',
      buttonText: json['button_text']?.toString() ?? '',
      sheetTitle: json['sheet_title']?.toString() ?? '',
      sheetSubtitle: json['sheet_subtitle']?.toString() ?? '',
      defaultSelectedPlan: json['default_selected_plan']?.toString() ?? '',
      restoreText: json['restore_text']?.toString() ?? '',
      termsText: json['terms_text']?.toString() ?? '',
      privacyText: json['privacy_text']?.toString() ?? '',
      closeText: json['close_text']?.toString() ?? '',
      planOrder: order,
      plans: plans,
    );
  }

  List<PaywallPlanConfig> get orderedPlans {
    if (planOrder.isEmpty) return plans;
    final byId = {for (final p in plans) p.planId: p};
    final ordered = <PaywallPlanConfig>[];
    for (final id in planOrder) {
      final plan = byId[id];
      if (plan != null) ordered.add(plan);
    }
    if (ordered.isEmpty) return plans;
    return ordered;
  }
}

class PaywallConfig {
  final String paywallId;
  final String screenTitle;
  final String screenSubtitle;
  final String restoreText;
  final String termsText;
  final String privacyText;
  final String ctaButtonText;
  final String footerText;
  final String defaultSelectedPlan;
  final List<String> planOrder;
  final List<String> benefits;
  final List<PaywallCarouselConfig> carousel;
  final List<PaywallPlanConfig> plans;
  final PaywallViewAllConfig viewAll;

  /// Content comes from Remote Config; when RC has no value the in-app
  /// fallback JSON is parsed instead (see default_paywall_config.dart).
  /// Anything still missing stays empty and the paywall hides that part.
  const PaywallConfig({
    this.paywallId = '',
    this.screenTitle = '',
    this.screenSubtitle = '',
    this.restoreText = '',
    this.termsText = '',
    this.privacyText = '',
    this.ctaButtonText = '',
    this.footerText = '',
    this.defaultSelectedPlan = '',
    this.planOrder = const [],
    this.benefits = const [],
    this.carousel = const [],
    this.plans = const [],
    this.viewAll = const PaywallViewAllConfig(),
  });

  factory PaywallConfig.fromJson(Map<String, dynamic> json) {
    final plansRaw = json['plans'];
    final plans = <PaywallPlanConfig>[];
    if (plansRaw is List) {
      for (final item in plansRaw) {
        if (item is Map<String, dynamic>) {
          plans.add(PaywallPlanConfig.fromJson(item));
        } else if (item is Map) {
          plans.add(
            PaywallPlanConfig.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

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

    final orderRaw = json['plan_order'];
    final order = orderRaw is List
        ? orderRaw.map((e) => e.toString()).toList()
        : plans.map((p) => p.planId).toList();

    final viewAllRaw = json['view_all'];
    final viewAll = viewAllRaw is Map<String, dynamic>
        ? PaywallViewAllConfig.fromJson(viewAllRaw)
        : viewAllRaw is Map
        ? PaywallViewAllConfig.fromJson(Map<String, dynamic>.from(viewAllRaw))
        : const PaywallViewAllConfig();

    String str(String key) => json[key]?.toString().trim() ?? '';

    return PaywallConfig(
      paywallId: str('paywall_id'),
      screenTitle: str('screen_title'),
      screenSubtitle: str('screen_subtitle'),
      restoreText: str('restore_text'),
      termsText: str('terms_text'),
      privacyText: str('privacy_text'),
      ctaButtonText: str('cta_button_text'),
      footerText: str('footer_text'),
      defaultSelectedPlan: str('default_selected_plan'),
      planOrder: order,
      benefits: benefits,
      carousel: carousel,
      plans: plans,
      viewAll: viewAll,
    );
  }

  List<PaywallPlanConfig> get orderedPlans {
    if (plans.isEmpty) return const [];
    if (planOrder.isEmpty) return plans;
    final byId = {for (final p in plans) p.planId: p};
    final ordered = <PaywallPlanConfig>[];
    for (final id in planOrder) {
      final plan = byId[id];
      if (plan != null) ordered.add(plan);
    }
    return ordered.isNotEmpty ? ordered : plans;
  }

  PaywallPlanConfig? planById(String id) {
    for (final plan in plans) {
      if (plan.planId == id) return plan;
    }
    return null;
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

  List<PaywallPlanModel> toUiPlans() {
    // Prices are filled by PaywallController from RevenueCat only.
    return orderedPlans.map((p) => p.toUiPlan()).toList();
  }
}
