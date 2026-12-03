/// Store / RevenueCat offer state for one plan product.
enum SubscriptionOfferKind { none, trial, intro }

class SubscriptionOfferInfo {
  final SubscriptionOfferKind kind;
  final String price;
  final String introPrice;
  final String trialText;
  final String trialDays;

  const SubscriptionOfferInfo({
    this.kind = SubscriptionOfferKind.none,
    this.price = '',
    this.introPrice = '',
    this.trialText = '',
    this.trialDays = '',
  });

  bool get hasTrial => kind == SubscriptionOfferKind.trial;
  bool get hasIntro => kind == SubscriptionOfferKind.intro;

  static const SubscriptionOfferInfo empty = SubscriptionOfferInfo();
}
