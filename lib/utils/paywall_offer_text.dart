import '../data/models/offer_dialog_config_model.dart';
import '../data/models/paywall_config_model.dart';
import '../data/models/subscription_offer_info.dart';

/// Resolves paywall / offer copy from Remote Config using store offer state.
class PaywallOfferText {
  PaywallOfferText._();

  static String applyTokens(
    String raw, {
    required SubscriptionOfferInfo offer,
    String fallbackPrice = '',
  }) {
    final price = offer.price.trim().isNotEmpty
        ? offer.price.trim()
        : fallbackPrice.trim();
    final intro = offer.introPrice.trim().isNotEmpty
        ? offer.introPrice.trim()
        : price;
    final trialText =
        offer.trialText.trim().isNotEmpty ? offer.trialText.trim() : 'Free Trial';
    final trialDays =
        offer.trialDays.trim().isNotEmpty ? offer.trialDays.trim() : '';

    return raw
        .replaceAll('{price}', price)
        .replaceAll('{intro_price}', intro)
        .replaceAll('{trial_text}', trialText)
        .replaceAll('{trial_days}', trialDays);
  }

  /// Plan card subtitle / credits line.
  static String planSubtitle(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial && plan.trialPlanSubtitle.trim().isNotEmpty) {
      return applyTokens(plan.trialPlanSubtitle, offer: offer);
    }
    if (offer.hasIntro && plan.introPlanSubtitle.trim().isNotEmpty) {
      return applyTokens(
        plan.introPlanSubtitle,
        offer: offer,
        fallbackPrice: plan.displayPrice,
      );
    }
    return plan.planSubtitle;
  }

  /// Visible price on plan card.
  static String planPrice(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasIntro && offer.introPrice.trim().isNotEmpty) {
      return offer.introPrice.trim();
    }
    if (offer.price.trim().isNotEmpty) return offer.price.trim();
    return plan.displayPrice;
  }

  /// Period / pricing subtext next to price.
  static String planPeriod(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer,
  ) {
    return applyTokens(
      plan.pricingSubtext,
      offer: offer,
      fallbackPrice: plan.displayPrice,
    );
  }

  static String planCta(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer, {
    String screenCta = '',
  }) {
    final fallback =
        plan.ctaButtonText.trim().isNotEmpty ? plan.ctaButtonText : screenCta;
    if (offer.hasTrial && plan.trialCtaButtonText.trim().isNotEmpty) {
      return applyTokens(plan.trialCtaButtonText, offer: offer);
    }
    if (offer.hasIntro && plan.introCtaButtonText.trim().isNotEmpty) {
      return applyTokens(
        plan.introCtaButtonText,
        offer: offer,
        fallbackPrice: plan.displayPrice,
      );
    }
    return applyTokens(
      fallback,
      offer: offer,
      fallbackPrice: plan.displayPrice,
    );
  }

  static String planFooter(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer, {
    String screenFooter = '',
  }) {
    final raw = plan.footerText.trim().isNotEmpty
        ? plan.footerText
        : screenFooter;
    return applyTokens(
      raw,
      offer: offer,
      fallbackPrice: plan.displayPrice,
    );
  }

  // ── Offer dialog ───────────────────────────────────────────

  static String offerHighlight(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial &&
        config.trialOfferHighlightText.trim().isNotEmpty) {
      return applyTokens(config.trialOfferHighlightText, offer: offer);
    }
    if (offer.hasIntro &&
        config.introOfferHighlightText.trim().isNotEmpty) {
      return applyTokens(config.introOfferHighlightText, offer: offer);
    }
    return applyTokens(config.offerHighlightText, offer: offer);
  }

  static String offerCta(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial && config.trialCtaButtonText.trim().isNotEmpty) {
      return applyTokens(config.trialCtaButtonText, offer: offer);
    }
    if (offer.hasIntro && config.introCtaButtonText.trim().isNotEmpty) {
      return applyTokens(config.introCtaButtonText, offer: offer);
    }
    return applyTokens(config.ctaButtonText, offer: offer);
  }

  static String offerPriceSubtext(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial && config.trialPriceSubtext.trim().isNotEmpty) {
      return applyTokens(config.trialPriceSubtext, offer: offer);
    }
    if (offer.hasIntro && config.introPriceSubtext.trim().isNotEmpty) {
      return applyTokens(config.introPriceSubtext, offer: offer);
    }
    return applyTokens(config.priceSubtext, offer: offer);
  }

  static String offerDiscountPrice(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasIntro && offer.introPrice.trim().isNotEmpty) {
      return offer.introPrice.trim();
    }
    if (offer.price.trim().isNotEmpty && config.discountPriceText.trim().isEmpty) {
      return offer.price.trim();
    }
    return config.discountPriceText;
  }

  static String offerOriginalPrice(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.price.trim().isNotEmpty) return offer.price.trim();
    return config.originalPriceText;
  }
}
