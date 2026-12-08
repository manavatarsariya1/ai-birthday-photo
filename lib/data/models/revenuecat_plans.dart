import 'package:purchases_flutter/purchases_flutter.dart';

import 'paywall_config_model.dart';

/// Turns a RevenueCat offering (served for a placement) into paywall plans.
///
/// From RevenueCat:
///  • which plans + their order → the offering's packages, in dashboard order;
///  • price / trial / intro     → the store product (see PaywallOfferText).
///
/// Plan text, highest priority first:
///  1. Remote Config `plans` / `view_all_plans` (passed as [planTexts]);
///  2. offering metadata `plans` (RevenueCat dashboard → Offering → Metadata);
///  3. defaults (title from the billing period or the coin count, `/week`
///     etc. price suffix, the screen's text templates).
///
/// A text entry's `plan_id` may be the store product id (`yearly_pro:1year`),
/// the product id without the base plan (`yearly_pro`), the package id
/// (`$rc_annual`), a period name (`weekly` / `monthly` / `yearly`) or, on
/// the coin paywall, any id with the same coin count (`coins_500`).
/// Text for a plan that is not in the offering is ignored.
class RevenueCatPlans {
  RevenueCatPlans._();

  /// Plans in the offering's package order.
  static List<PaywallPlanConfig> fromOffering(
    Offering offering, {
    required PaywallConfig config,
    required bool isCoin,
    Map<String, Map<String, dynamic>> planTexts = const {},
  }) {
    final metadata = _metadataTexts(offering);
    return offering.availablePackages.map((package) {
      final product = package.storeProduct;
      final productId = product.identifier.trim();
      final coins = isCoin ? _coinsFrom(productId) : 0;

      final defaults = <String, dynamic>{
        'plan_title': isCoin
            ? (coins > 0 ? '$coins Coins' : _cleanTitle(product.title))
            : _periodTitle(package),
        'plan_subtitle': '',
        'pricing_subtext': isCoin ? '' : _periodSuffix(package),
        'trial_plan_subtitle': config.trialPlanSubtitle,
        'intro_plan_subtitle': config.introPlanSubtitle,
        'footer_text': '',
        'credits': '',
        'trial_credits': '',
        'trial_pricing_subtext': '',
        'intro_pricing_subtext': '',
        'intro_credits': '',
        'cta_button_text': config.ctaButtonText,
        'trial_cta_button_text': config.trialCtaButtonText,
        'intro_cta_button_text': config.introCtaButtonText,
        'show_badge': false,
        'badge_text': '',
        'coins': coins,
      };
      // The plan id is always the store product id.
      return PaywallPlanConfig.fromJson({
        ...defaults,
        ...?_textFor(metadata, package, isCoin),
        ...?_textFor(planTexts, package, isCoin),
        'plan_id': productId,
      });
    }).toList();
  }

  /// Selected plan: [preferred] (Remote Config `default_selected_plan`),
  /// else metadata `default_selected_plan`, else the first plan — each only
  /// when it is in the offering.
  static String defaultSelected(
    Offering offering,
    List<PaywallPlanConfig> plans, {
    String preferred = '',
    bool isCoin = false,
  }) {
    if (plans.isEmpty) return '';
    final ids = plans.map((p) => p.planId).toSet();
    final wanted = [
      preferred.trim(),
      offering.metadata['default_selected_plan']?.toString().trim() ?? '',
    ];
    for (final key in wanted) {
      if (key.isEmpty) continue;
      final package = _packageFor(key, offering.availablePackages, isCoin);
      final id = package?.storeProduct.identifier.trim();
      if (id != null && ids.contains(id)) return id;
    }
    return plans.first.planId;
  }

  static Map<String, Map<String, dynamic>> _metadataTexts(Offering offering) {
    final raw = offering.metadata['plans'];
    final out = <String, Map<String, dynamic>>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is Map) {
          out[key.toString().trim()] = Map<String, dynamic>.from(value)
            ..remove('plan_id');
        }
      });
    }
    return out;
  }

  /// Text for [package]: an exact id match first, then a period / coin alias.
  static Map<String, dynamic>? _textFor(
    Map<String, Map<String, dynamic>> texts,
    Package package,
    bool isCoin,
  ) {
    if (texts.isEmpty) return null;
    for (final e in texts.entries) {
      if (_exact(e.key, package)) return e.value;
    }
    for (final e in texts.entries) {
      if (_alias(e.key, package, isCoin)) return e.value;
    }
    return null;
  }

  static Package? _packageFor(String key, List<Package> packages, bool isCoin) {
    for (final p in packages) {
      if (_exact(key, p)) return p;
    }
    for (final p in packages) {
      if (_alias(key, p, isCoin)) return p;
    }
    return null;
  }

  static bool _exact(String key, Package package) {
    final k = key.trim().toLowerCase();
    if (k.isEmpty) return false;
    final productId = package.storeProduct.identifier.trim().toLowerCase();
    return k == productId ||
        k == productId.split(':').first ||
        k == package.identifier.trim().toLowerCase();
  }

  static bool _alias(String key, Package package, bool isCoin) {
    final k = key.trim().toLowerCase();
    if (k.isEmpty) return false;
    if (isCoin) {
      final coins = _coinsFrom(package.storeProduct.identifier);
      return coins > 0 && _coinsFrom(k) == coins;
    }
    final period = _periodTitle(package).toLowerCase();
    switch (period) {
      case 'weekly':
        return k == 'weekly' || k == 'week';
      case 'monthly':
        return k == 'monthly' || k == 'month';
      case 'yearly':
        return k == 'yearly' || k == 'year' || k == 'annual';
      case 'lifetime':
        return k == 'lifetime';
    }
    return k == period;
  }

  /// `coins_500` → 500.
  static int _coinsFrom(String productId) {
    final match = RegExp(r'(\d+)').firstMatch(productId);
    return match == null ? 0 : int.tryParse(match.group(1)!) ?? 0;
  }

  /// Play titles look like "Weekly Pro (Birthday Photo & Video Maker)".
  static String _cleanTitle(String title) =>
      title.replaceAll(RegExp(r'\s*\(.*\)\s*$'), '').trim();

  static String _isoPeriod(Package package) =>
      (package.storeProduct.subscriptionPeriod ?? '').toUpperCase();

  static String _periodTitle(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 'Weekly';
      case PackageType.monthly:
        return 'Monthly';
      case PackageType.twoMonth:
        return '2 Months';
      case PackageType.threeMonth:
        return '3 Months';
      case PackageType.sixMonth:
        return '6 Months';
      case PackageType.annual:
        return 'Yearly';
      case PackageType.lifetime:
        return 'Lifetime';
      default:
        break;
    }
    switch (_isoPeriod(package)) {
      case 'P1W':
      case 'P7D':
        return 'Weekly';
      case 'P1M':
      case 'P4W':
        return 'Monthly';
      case 'P3M':
        return '3 Months';
      case 'P6M':
        return '6 Months';
      case 'P1Y':
      case 'P12M':
        return 'Yearly';
    }
    return _cleanTitle(package.storeProduct.title);
  }

  static String _periodSuffix(Package package) {
    final iso = _isoPeriod(package);
    if (iso == 'P1W' || iso == 'P7D') return '/week';
    if (iso == 'P1M' || iso == 'P4W') return '/month';
    if (iso == 'P1Y' || iso == 'P12M') return '/year';
    if (iso == 'P3M') return '/3 months';
    if (iso == 'P6M') return '/6 months';
    switch (package.packageType) {
      case PackageType.weekly:
        return '/week';
      case PackageType.monthly:
        return '/month';
      case PackageType.annual:
        return '/year';
      default:
        return '';
    }
  }
}
