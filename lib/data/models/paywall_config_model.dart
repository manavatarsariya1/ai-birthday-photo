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
    this.ctaButtonText = 'Continue',
    this.introCtaButtonText = '',
    this.trialCtaButtonText = '',
    this.displayPrice = '',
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
      showBadge: json['show_badge'] == true ||
          json['show_badge']?.toString().toLowerCase() == 'true',
      badgeText: json['badge_text']?.toString() ?? '',
      ctaButtonText: json['cta_button_text']?.toString() ?? 'Continue',
      introCtaButtonText: json['intro_cta_button_text']?.toString() ?? '',
      trialCtaButtonText: json['trial_cta_button_text']?.toString() ?? '',
      displayPrice: json['display_price']?.toString() ??
          json['price']?.toString() ??
          '',
    );
  }

  PaywallPlanModel toUiPlan({String fallbackPrice = ''}) {
    return PaywallPlanModel(
      id: planId,
      title: planTitle,
      price: displayPrice.isNotEmpty ? displayPrice : fallbackPrice,
      period: pricingSubtext,
      credits: planSubtitle,
      discountBadge: showBadge && badgeText.trim().isNotEmpty ? badgeText : null,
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
      isVideo: json['is_video'] == true ||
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
    this.buttonText = 'View all plans',
    this.sheetTitle = '',
    this.sheetSubtitle = '',
    this.defaultSelectedPlan = '',
    this.restoreText = 'Restore Purchase',
    this.termsText = 'Terms of Use',
    this.privacyText = 'Privacy Policy',
    this.closeText = 'Close',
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
      enabled: json['enabled'] == true ||
          json['enabled']?.toString().toLowerCase() == 'true',
      buttonText: json['button_text']?.toString() ?? 'View all plans',
      sheetTitle: json['sheet_title']?.toString() ?? '',
      sheetSubtitle: json['sheet_subtitle']?.toString() ?? '',
      defaultSelectedPlan: json['default_selected_plan']?.toString() ?? '',
      restoreText: json['restore_text']?.toString() ?? 'Restore Purchase',
      termsText: json['terms_text']?.toString() ?? 'Terms of Use',
      privacyText: json['privacy_text']?.toString() ?? 'Privacy Policy',
      closeText: json['close_text']?.toString() ?? 'Close',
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

  const PaywallConfig({
    this.paywallId = 'paywall1',
    this.screenTitle = 'Unlock Your Birthday Magic',
    this.screenSubtitle =
        'Create stunning AI birthday photos, videos and personalized wishes',
    this.restoreText = 'Restore',
    this.termsText = 'Terms of Use',
    this.privacyText = 'Privacy Policy',
    this.ctaButtonText = 'Continue',
    this.footerText = 'Auto Renewable, Cancel Anytime',
    this.defaultSelectedPlan = 'yearly',
    this.planOrder = const ['yearly', 'monthly', 'weekly'],
    this.benefits = const [
      'Creative Birthday & Anniversary Photos',
      'Access Premium Templates',
      'Generate Cinematic Birthday Videos',
      'Get More AI Generation Credits',
    ],
    this.carousel = const [
      PaywallCarouselConfig(title: 'Birthday Image'),
      PaywallCarouselConfig(title: 'Birthday Video', isVideo: true),
      PaywallCarouselConfig(title: 'Birthday Caption'),
      PaywallCarouselConfig(title: 'Anniversary Moment'),
    ],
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
        ? benefitsRaw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : <String>[];

    final orderRaw = json['plan_order'];
    final order = orderRaw is List
        ? orderRaw.map((e) => e.toString()).toList()
        : plans.map((p) => p.planId).toList();

    final viewAllRaw = json['view_all'];
    final viewAll = viewAllRaw is Map<String, dynamic>
        ? PaywallViewAllConfig.fromJson(viewAllRaw)
        : viewAllRaw is Map
            ? PaywallViewAllConfig.fromJson(
                Map<String, dynamic>.from(viewAllRaw),
              )
            : const PaywallViewAllConfig();

    return PaywallConfig(
      paywallId: json['paywall_id']?.toString() ?? 'paywall1',
      screenTitle:
          json['screen_title']?.toString() ?? 'Unlock Your Birthday Magic',
      screenSubtitle: json['screen_subtitle']?.toString() ??
          'Create stunning AI birthday photos, videos and personalized wishes',
      restoreText: json['restore_text']?.toString() ?? 'Restore',
      termsText: json['terms_text']?.toString() ?? 'Terms of Use',
      privacyText: json['privacy_text']?.toString() ?? 'Privacy Policy',
      ctaButtonText: json['cta_button_text']?.toString() ?? 'Continue',
      footerText: json['footer_text']?.toString() ??
          'Auto Renewable, Cancel Anytime',
      defaultSelectedPlan:
          json['default_selected_plan']?.toString() ?? 'yearly',
      planOrder: order,
      benefits: benefits.isNotEmpty
          ? benefits
          : const [
              'Creative Birthday & Anniversary Photos',
              'Access Premium Templates',
              'Generate Cinematic Birthday Videos',
              'Get More AI Generation Credits',
            ],
      carousel: carousel.isNotEmpty
          ? carousel
          : const [
              PaywallCarouselConfig(title: 'Birthday Image'),
              PaywallCarouselConfig(title: 'Birthday Video', isVideo: true),
              PaywallCarouselConfig(title: 'Birthday Caption'),
              PaywallCarouselConfig(title: 'Anniversary Moment'),
            ],
      // Never ship an empty plan list — fall back to built-in defaults.
      plans: plans.isNotEmpty ? plans : _defaultPlans,
      viewAll: viewAll,
    );
  }

  static const List<PaywallPlanConfig> _defaultPlans = [
    PaywallPlanConfig(
      planId: 'yearly',
      planTitle: 'Yearly',
      planSubtitle: '1200 Credits',
      pricingSubtext: '/Year',
      footerText: 'Cancel anytime. Billed yearly.',
      showBadge: true,
      badgeText: '50% Off',
      ctaButtonText: 'Continue',
      displayPrice: '\$29.99',
    ),
    PaywallPlanConfig(
      planId: 'monthly',
      planTitle: 'Monthly',
      planSubtitle: '600 Credits',
      pricingSubtext: '/month',
      footerText: 'Cancel anytime. Billed monthly.',
      showBadge: true,
      badgeText: '30% Off',
      ctaButtonText: 'Continue',
      displayPrice: '\$9.99',
    ),
    PaywallPlanConfig(
      planId: 'weekly',
      planTitle: 'Weekly',
      planSubtitle: '200 Credits',
      pricingSubtext: '/Week',
      footerText: 'Cancel anytime. Billed weekly.',
      showBadge: false,
      ctaButtonText: 'Continue',
      displayPrice: '\$4.99',
    ),
  ];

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

  static const Map<String, String> _fallbackPrices = {
    'yearly': '\$29.99',
    'monthly': '\$9.99',
    'weekly': '\$4.99',
  };

  List<PaywallPlanModel> toUiPlans() {
    return orderedPlans
        .map(
          (p) => p.toUiPlan(
            fallbackPrice: _fallbackPrices[p.planId] ?? '',
          ),
        )
        .toList();
  }
}
