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

  /// Content comes from Remote Config; when RC has no value the in-app
  /// fallback JSON is parsed instead (see default_offer_dialog_config.dart).
  /// Anything still missing stays empty and the offer dialog hides that part.
  const OfferDialogConfig({
    this.planId = '',
    this.headerBadgeText = '',
    this.title = '',
    this.titleHighlight = '',
    this.titleSuffix = '',
    this.subtitle = '',
    this.discountBadgeText = '',
    this.planTitle = '',
    this.planSubtitle = '',
    this.offerHighlightText = '',
    this.introOfferHighlightText = '',
    this.trialOfferHighlightText = '',
    this.timerPrefixText = '',
    this.timerDurationSeconds = 0,
    this.oldPriceLabel = '',
    this.discountPriceLabel = '',
    this.originalPriceText = '',
    this.discountPriceText = '',
    this.priceSubtext = '',
    this.introPriceSubtext = '',
    this.trialPriceSubtext = '',
    this.ctaButtonText = '',
    this.introCtaButtonText = '',
    this.trialCtaButtonText = '',
    this.termsSubtext = '',
    this.dismissText = '',
    this.features = const [],
  });

  /// True when RC sent nothing usable — the dialog is then not shown.
  bool get isEmpty =>
      title.isEmpty &&
      titleHighlight.isEmpty &&
      titleSuffix.isEmpty &&
      subtitle.isEmpty &&
      ctaButtonText.isEmpty &&
      introCtaButtonText.isEmpty &&
      trialCtaButtonText.isEmpty &&
      features.isEmpty;

  factory OfferDialogConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const OfferDialogConfig();

    String str(dynamic v) => v?.toString().trim() ?? '';

    int secs(dynamic v) {
      const max = 60 * 60 * 24 * 30;
      if (v is num) return v.toInt().clamp(0, max);
      return int.tryParse(v?.toString() ?? '')?.clamp(0, max) ?? 0;
    }

    List<String> featureList(dynamic v) {
      if (v is! List) return const [];
      return v
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }

    final title = str(json['title']);
    final highlight = str(json['title_highlight']);
    // Keep RC's leading space in the suffix (" Time Offer").
    final rawSuffix = json['title_suffix']?.toString() ?? '';
    final suffix = rawSuffix.trim().isEmpty ? '' : rawSuffix;

    // Title: either highlight + suffix from RC, or the plain `title`
    // (first word highlighted).
    String titleHighlight = highlight;
    String titleSuffix = suffix;
    if (highlight.isEmpty && suffix.isEmpty && title.isNotEmpty) {
      final parts = title.split(' ');
      titleHighlight = parts.first;
      titleSuffix = parts.length > 1 ? ' ${parts.skip(1).join(' ')}' : '';
    } else if (highlight.isNotEmpty && suffix.isEmpty && title.isNotEmpty) {
      titleSuffix = title.replaceFirst(highlight, '');
    }

    return OfferDialogConfig(
      planId: str(json['plan_id']),
      headerBadgeText: str(json['header_badge_text']),
      title: title,
      titleHighlight: titleHighlight,
      titleSuffix: titleSuffix,
      subtitle: str(json['subtitle']),
      discountBadgeText: str(json['discount_badge_text']),
      planTitle: str(json['plan_title']),
      planSubtitle: str(json['plan_subtitle']),
      offerHighlightText: str(json['offer_highlight_text']),
      introOfferHighlightText: str(json['intro_offer_highlight_text']),
      trialOfferHighlightText: str(json['trial_offer_highlight_text']),
      timerPrefixText: str(json['timer_prefix_text']),
      timerDurationSeconds: secs(json['timer_duration_seconds']),
      oldPriceLabel: str(json['old_price_label']),
      discountPriceLabel: str(json['discount_price_label']),
      originalPriceText: str(json['original_price_text']),
      discountPriceText: str(json['discount_price_text']),
      priceSubtext: str(json['price_subtext']),
      introPriceSubtext: str(json['intro_price_subtext']),
      trialPriceSubtext: str(json['trial_price_subtext']),
      ctaButtonText: str(json['cta_button_text']),
      introCtaButtonText: str(json['intro_cta_button_text']),
      trialCtaButtonText: str(json['trial_cta_button_text']),
      termsSubtext: str(json['terms_subtext']),
      dismissText: str(json['dismiss_text']),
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
        .replaceAll('{trial_text}', trialText ?? '');
  }

  /// Splits discount badge into up to 2 lines for the ribbon UI.
  (String line1, String line2) get discountBadgeLines {
    final t = discountBadgeText.trim();
    if (t.isEmpty) return ('', '');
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
