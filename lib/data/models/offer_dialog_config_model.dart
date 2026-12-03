class OfferDialogConfig {
  final String planId;
  final String headerBadgeText;
  final String title;
  final String titleHighlight;
  final String titleSuffix;
  final String subtitle;
  final String discountBadgeText;
  final String planTitle;
  final String planSubtitle;
  final String offerHighlightText;
  final String introOfferHighlightText;
  final String trialOfferHighlightText;
  final String timerPrefixText;
  final int timerDurationSeconds;
  final String oldPriceLabel;
  final String discountPriceLabel;
  final String originalPriceText;
  final String discountPriceText;
  final String priceSubtext;
  final String introPriceSubtext;
  final String trialPriceSubtext;
  final String ctaButtonText;
  final String introCtaButtonText;
  final String trialCtaButtonText;
  final String termsSubtext;
  final String dismissText;
  final List<String> features;

  const OfferDialogConfig({
    this.planId = 'yearly',
    this.headerBadgeText = 'SPECIAL OFFER FOR YOU',
    this.title = 'Limited Time Offer',
    this.titleHighlight = 'Limited',
    this.titleSuffix = ' Time Offer',
    this.subtitle =
        'Unlock premium birthday image & video at a special discount',
    this.discountBadgeText = '50% OFF',
    this.planTitle = 'Yearly Access',
    this.planSubtitle = 'All premium birthday features unlocked',
    this.offerHighlightText = 'Special intro offer',
    this.introOfferHighlightText = 'Try for only {intro_price}',
    this.trialOfferHighlightText = '{trial_text}',
    this.timerPrefixText = 'Offer ends in ',
    this.timerDurationSeconds = 107999,
    this.oldPriceLabel = 'Old Price',
    this.discountPriceLabel = 'Discount Price',
    this.originalPriceText = '\$49.99',
    this.discountPriceText = '\$19.99',
    this.priceSubtext = '/year',
    this.introPriceSubtext = '/ first year',
    this.trialPriceSubtext = 'then {price}/year',
    this.ctaButtonText = 'Claim Discount Now',
    this.introCtaButtonText = 'Claim Offer for {intro_price}',
    this.trialCtaButtonText = 'Start {trial_text} & Continue',
    this.termsSubtext = 'Then {price}/year. Auto-renews. Cancel anytime.',
    this.dismissText = 'Maybe Later',
    this.features = const [
      'More AI\nGenerations',
      'Birthday\nVideos',
      'Premium\nTemplates',
      'No\nWatermark',
    ],
  });

  factory OfferDialogConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OfferDialogConfig();

    String str(dynamic v, [String fallback = '']) {
      final s = v?.toString().trim();
      if (s == null || s.isEmpty) return fallback;
      return s;
    }

    int secs(dynamic v, [int fallback = 107999]) {
      if (v is int) return v < 0 ? 0 : v;
      if (v is num) return v.toInt().clamp(0, 60 * 60 * 24 * 30);
      return int.tryParse(v?.toString() ?? '')?.clamp(0, 60 * 60 * 24 * 30) ??
          fallback;
    }

    List<String> featureList(dynamic v) {
      if (v is! List) return const OfferDialogConfig().features;
      final out = <String>[];
      for (final item in v) {
        final s = item?.toString().trim() ?? '';
        if (s.isNotEmpty) out.add(s);
      }
      return out.isEmpty ? const OfferDialogConfig().features : out;
    }

    final title = str(json['title'], 'Limited Time Offer');
    final highlight = str(json['title_highlight']);
    final suffix = str(json['title_suffix']);

    return OfferDialogConfig(
      planId: str(json['plan_id'], 'yearly'),
      headerBadgeText: str(json['header_badge_text'], 'SPECIAL OFFER FOR YOU'),
      title: title,
      titleHighlight: highlight.isNotEmpty
          ? highlight
          : (title.contains(' ') ? title.split(' ').first : title),
      titleSuffix: suffix.isNotEmpty
          ? suffix
          : (highlight.isNotEmpty
              ? title.replaceFirst(highlight, '')
              : (title.contains(' ')
                  ? ' ${title.split(' ').skip(1).join(' ')}'
                  : '')),
      subtitle: str(
        json['subtitle'],
        'Unlock premium birthday image & video at a special discount',
      ),
      discountBadgeText: str(json['discount_badge_text'], '50% OFF'),
      planTitle: str(json['plan_title'], 'Yearly Access'),
      planSubtitle:
          str(json['plan_subtitle'], 'All premium birthday features unlocked'),
      offerHighlightText:
          str(json['offer_highlight_text'], 'Special intro offer'),
      introOfferHighlightText: str(
        json['intro_offer_highlight_text'],
        'Try for only {intro_price}',
      ),
      trialOfferHighlightText:
          str(json['trial_offer_highlight_text'], '{trial_text}'),
      timerPrefixText: str(json['timer_prefix_text'], 'Offer ends in '),
      timerDurationSeconds: secs(json['timer_duration_seconds']),
      oldPriceLabel: str(json['old_price_label'], 'Old Price'),
      discountPriceLabel: str(json['discount_price_label'], 'Discount Price'),
      originalPriceText: str(json['original_price_text'], '\$49.99'),
      discountPriceText: str(json['discount_price_text'], '\$19.99'),
      priceSubtext: str(json['price_subtext'], '/year'),
      introPriceSubtext: str(json['intro_price_subtext'], '/ first year'),
      trialPriceSubtext: str(json['trial_price_subtext'], 'then {price}/year'),
      ctaButtonText: str(json['cta_button_text'], 'Claim Discount Now'),
      introCtaButtonText:
          str(json['intro_cta_button_text'], 'Claim Offer for {intro_price}'),
      trialCtaButtonText:
          str(json['trial_cta_button_text'], 'Start {trial_text} & Continue'),
      termsSubtext: str(
        json['terms_subtext'],
        'Then {price}/year. Auto-renews. Cancel anytime.',
      ),
      dismissText: str(json['dismiss_text'], 'Maybe Later'),
      features: featureList(json['features']),
    );
  }

  /// Replaces `{price}`, `{intro_price}`, `{trial_text}` tokens.
  /// Prices must come from RevenueCat — no RC JSON price fallback.
  String applyTokens(
    String raw, {
    String? price,
    String? introPrice,
    String? trialText,
  }) {
    return raw
        .replaceAll('{price}', price ?? '')
        .replaceAll('{intro_price}', introPrice ?? '')
        .replaceAll('{trial_text}', trialText ?? 'Free Trial');
  }

  /// Splits discount badge into up to 2 lines for the ribbon UI.
  (String line1, String line2) get discountBadgeLines {
    final t = discountBadgeText.trim();
    if (t.isEmpty) return ('50%', 'OFF');
    final parts = t.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return (parts.first, parts.sublist(1).join(' '));
    }
    if (t.contains('%')) {
      final i = t.indexOf('%');
      return (t.substring(0, i + 1).trim(), t.substring(i + 1).trim());
    }
    return (t, '');
  }
}
