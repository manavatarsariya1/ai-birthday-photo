enum PaywallFlowSource { onboarding, reopen, inapp }

class PaywallFlowContext {
  final bool enabled;
  final String paywallType;
  final bool adsOnClose;
  final bool adsOnCloseFirstTime;
  final String adType;
  final bool isHardPaywall;
  final bool showCloseButton;
  final int closeButtonDelaySeconds;
  final bool blockSystemBack;
  final bool openSpecialOfferOnClose;
  final bool specialOfferShowCloseButton;
  final int specialOfferCloseButtonDelaySeconds;
  final String onCloseRedirect;

  const PaywallFlowContext({
    this.enabled = true,
    this.paywallType = 'paywall1',
    this.adsOnClose = false,
    this.adsOnCloseFirstTime = false,
    this.adType = 'interstitial',
    this.isHardPaywall = false,
    this.showCloseButton = true,
    this.closeButtonDelaySeconds = 0,
    this.blockSystemBack = false,
    this.openSpecialOfferOnClose = false,
    this.specialOfferShowCloseButton = true,
    this.specialOfferCloseButtonDelaySeconds = 0,
    this.onCloseRedirect = 'home',
  });

  factory PaywallFlowContext.fromJson(
    Map<String, dynamic>? json, {
    bool defaultEnabled = true,
  }) {
    if (json == null) {
      return PaywallFlowContext(enabled: defaultEnabled);
    }

    bool flag(dynamic v, {bool fallback = false}) {
      if (v == true || v == 1) return true;
      if (v == false || v == 0) return false;
      if (v == null) return fallback;
      final s = v.toString().trim().toLowerCase();
      if (s == 'true' || s == '1' || s == 'yes') return true;
      if (s == 'false' || s == '0' || s == 'no') return false;
      return fallback;
    }

    int seconds(dynamic v, {int fallback = 0}) {
      if (v is int) return v < 0 ? 0 : v;
      if (v is num) return v.toInt().clamp(0, 60);
      return int.tryParse(v?.toString() ?? '')?.clamp(0, 60) ?? fallback;
    }

    return PaywallFlowContext(
      enabled: flag(json['enabled'], fallback: defaultEnabled),
      paywallType: json['paywall_type']?.toString() ?? 'paywall1',
      adsOnClose: flag(json['ads_on_close']),
      adsOnCloseFirstTime: flag(json['ads_on_close_first_time']),
      adType: json['ad_type']?.toString() ?? 'interstitial',
      isHardPaywall: flag(json['is_hard_paywall']),
      showCloseButton: flag(json['show_close_button'], fallback: true),
      closeButtonDelaySeconds: seconds(json['close_button_delay_seconds']),
      blockSystemBack: flag(json['block_system_back']),
      openSpecialOfferOnClose: flag(json['open_special_offer_on_close']),
      specialOfferShowCloseButton: flag(
        json['special_offer_show_close_button'],
        fallback: true,
      ),
      specialOfferCloseButtonDelaySeconds: seconds(
        json['special_offer_close_button_delay_seconds'],
      ),
      onCloseRedirect: json['on_close_redirect']?.toString() ?? 'home',
    );
  }
}

class PaywallFlowConfig {
  final PaywallFlowContext onboarding;
  final PaywallFlowContext reopen;
  final PaywallFlowContext inapp;

  const PaywallFlowConfig({
    this.onboarding = const PaywallFlowContext(
      enabled: true,
      blockSystemBack: true,
      closeButtonDelaySeconds: 2,
    ),
    this.reopen = const PaywallFlowContext(
      enabled: true,
      blockSystemBack: true,
      closeButtonDelaySeconds: 2,
    ),
    this.inapp = const PaywallFlowContext(
      enabled: true,
      adsOnCloseFirstTime: true,
      closeButtonDelaySeconds: 2,
    ),
  });

  factory PaywallFlowConfig.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? asMap(dynamic v) {
      if (v is Map<String, dynamic>) return v;
      if (v is Map) return Map<String, dynamic>.from(v);
      return null;
    }

    return PaywallFlowConfig(
      onboarding: PaywallFlowContext.fromJson(
        asMap(json['onboarding_flow']),
        defaultEnabled: true,
      ),
      reopen: PaywallFlowContext.fromJson(
        asMap(json['reopen_flow']),
        defaultEnabled: true,
      ),
      inapp: PaywallFlowContext.fromJson(
        asMap(json['inapp_flow']),
        defaultEnabled: true,
      ),
    );
  }

  PaywallFlowContext forSource(PaywallFlowSource source) {
    switch (source) {
      case PaywallFlowSource.onboarding:
        return onboarding;
      case PaywallFlowSource.reopen:
        return reopen;
      case PaywallFlowSource.inapp:
        return inapp;
    }
  }
}

/// Arguments passed to paywall route.
class PaywallRouteArgs {
  final PaywallFlowSource source;
  final PaywallFlowContext flow;

  /// Coin paywall (subscribed users buying coins): coin RC config, no top
  /// content, close shown at once, no offer dialog / close ad.
  final bool isCoin;

  /// Coin paywall analytics: what opened it (`coin_icon`,
  /// `insufficient_coins`).
  final String entry;

  const PaywallRouteArgs({
    required this.source,
    required this.flow,
    this.isCoin = false,
    this.entry = '',
  });
}
