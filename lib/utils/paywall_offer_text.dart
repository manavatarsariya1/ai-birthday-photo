import '../data/models/offer_dialog_config_model.dart';
import '../data/models/paywall_config_model.dart';
import '../data/models/subscription_offer_info.dart';

/// Resolves paywall / offer copy from Remote Config using store offer state.
///
/// Prices always come from RevenueCat only — never from RC JSON fallbacks.
/// If RevenueCat has no product yet, price fields stay empty.
class PaywallOfferText {
  PaywallOfferText._();

  static String applyTokens(
    String raw, {
    required SubscriptionOfferInfo offer,
  }) {
    final price = offer.price.trim();
    final intro = offer.introPrice.trim().isNotEmpty
        ? offer.introPrice.trim()
        : price;
    final trialText = offer.trialText.trim();
    final trialDays = offer.trialDays.trim().isNotEmpty
        ? offer.trialDays.trim()
        : '';

    return raw
        .replaceAll('{price}', price)
        .replaceAll('{intro_price}', intro)
        .replaceAll('{trial_text}', trialText)
        .replaceAll('{trial_days}', trialDays);
  }

  /// Line above the Continue button: trial subtitle for a trial plan, intro
  /// subtitle for an intro plan, else `plan_subtitle`.
  static String planSubtitle(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial && plan.trialPlanSubtitle.trim().isNotEmpty) {
      return applyTokens(plan.trialPlanSubtitle, offer: offer);
    }
    if (offer.hasIntro && plan.introPlanSubtitle.trim().isNotEmpty) {
      return applyTokens(plan.introPlanSubtitle, offer: offer);
    }
    return applyTokens(plan.planSubtitle, offer: offer);
  }

  /// Credits line on the plan card: `trial_credits` for a trial plan,
  /// `intro_credits` for an intro plan, else `credits`. An empty trial /
  /// intro value falls back to `credits`.
  static String planCredits(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial && plan.trialCredits.trim().isNotEmpty) {
      return applyTokens(plan.trialCredits, offer: offer).trim();
    }
    if (offer.hasIntro && plan.introCredits.trim().isNotEmpty) {
      return applyTokens(plan.introCredits, offer: offer).trim();
    }
    return applyTokens(plan.credits, offer: offer).trim();
  }

  /// Visible price on plan card — RevenueCat only.
  static String planPrice(PaywallPlanConfig plan, SubscriptionOfferInfo offer) {
    if (offer.hasIntro && offer.introPrice.trim().isNotEmpty) {
      return offer.introPrice.trim();
    }
    return offer.price.trim();
  }

  /// Text next to the price: `trial_pricing_subtext` for a trial plan,
  /// `intro_pricing_subtext` for an intro plan, else `pricing_subtext`.
  /// An empty trial / intro value falls back to `pricing_subtext`.
  static String planPeriod(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasTrial && plan.trialPricingSubtext.trim().isNotEmpty) {
      return applyTokens(plan.trialPricingSubtext, offer: offer).trim();
    }
    if (offer.hasIntro && plan.introPricingSubtext.trim().isNotEmpty) {
      return applyTokens(plan.introPricingSubtext, offer: offer).trim();
    }
    return applyTokens(plan.pricingSubtext, offer: offer).trim();
  }

  static String planCta(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer, {
    String screenCta = '',
  }) {
    final fallback = plan.ctaButtonText.trim().isNotEmpty
        ? plan.ctaButtonText
        : screenCta;
    if (offer.hasTrial && plan.trialCtaButtonText.trim().isNotEmpty) {
      return applyTokens(plan.trialCtaButtonText, offer: offer);
    }
    if (offer.hasIntro && plan.introCtaButtonText.trim().isNotEmpty) {
      return applyTokens(plan.introCtaButtonText, offer: offer);
    }
    return applyTokens(fallback, offer: offer);
  }

  static String planFooter(
    PaywallPlanConfig plan,
    SubscriptionOfferInfo offer, {
    String screenFooter = '',
  }) {
    final raw = plan.footerText.trim().isNotEmpty
        ? plan.footerText
        : screenFooter;
    return applyTokens(raw, offer: offer);
  }

  // ── Offer dialog ───────────────────────────────────────────

  /// Strictly per offer kind, Remote Config only: trial plan → trial text,
  /// intro plan → intro text, plain plan → normal text. No cross-fallback
  /// (a "50% off" line must never show on a free-trial plan).
  static String offerHighlight(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    final raw = offer.hasTrial
        ? config.trialOfferHighlightText
        : offer.hasIntro
        ? config.introOfferHighlightText
        : config.offerHighlightText;
    return applyTokens(raw, offer: offer).trim();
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

  /// Line under the offer price, e.g. trial: "then {price}/year".
  /// Strictly per offer kind, Remote Config only (see [offerHighlight]).
  static String offerPriceSubtext(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    final raw = offer.hasTrial
        ? config.trialPriceSubtext
        : offer.hasIntro
        ? config.introPriceSubtext
        : config.priceSubtext;
    return applyTokens(raw, offer: offer).trim();
  }

  /// Discount / intro / trial price — RevenueCat only (never RC JSON).
  static String offerDiscountPrice(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    if (offer.hasIntro && offer.introPrice.trim().isNotEmpty) {
      return offer.introPrice.trim();
    }
    if (offer.hasTrial && offer.introPrice.trim().isNotEmpty) {
      return offer.introPrice.trim();
    }
    return offer.price.trim();
  }

  /// Old / strikethrough price — from Remote Config only.
  static String offerOriginalPrice(
    OfferDialogConfig config,
    SubscriptionOfferInfo offer,
  ) {
    return config.originalPriceText.trim();
  }
}
