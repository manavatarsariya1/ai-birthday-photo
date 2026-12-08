import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

/// Meta (Facebook) SDK: app install / open events, purchases.
///
/// App ID and client token live in the native config, not here:
///  • Android → res/values/strings.xml (`facebook_app_id`,
///    `facebook_client_token`) read by AndroidManifest meta-data.
///  • iOS → Info.plist (`FacebookAppID`, `FacebookClientToken`).
class MetaSdkService {
  MetaSdkService._();

  static final FacebookAppEvents _sdk = FacebookAppEvents();
  static bool _ready = false;

  static bool get isReady => _ready;

  /// Call once at app start (after Firebase). Never throws.
  static Future<void> init() async {
    if (_ready) return;
    try {
      await _sdk.setAutoLogAppEventsEnabled(true);
      await _sdk.setAdvertiserIdCollectionEnabled(true);
      // Sends fb_mobile_activate_app (installs / app opens for Meta Ads).
      await _sdk.activateApp();
      _ready = true;
      if (kDebugMode) {
        final id = await _sdk.getApplicationId();
        debugPrint('📘 [Meta] SDK ready appId=$id');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('📘 [Meta] init failed: $e');
    }
  }

  // iOS: the Meta SDK reads tracking consent from App Tracking Transparency
  // itself (setAdvertiserTracking is deprecated), so nothing to pass here.

  /// `source` param on every Meta purchase event (identifies this app).
  static const String purchaseSource = 'BirthdayPhoto_InApp_Purchase';

  /// Purchase for Meta Ads (ROAS / value optimisation).
  ///
  /// [amount] = what the user pays now (0 for a free trial, the intro price
  /// for an intro offer, else the price). [regularPrice] = the plan's normal
  /// price.
  ///  • amount ≤ 0 (free-trial start, no charge) → standard `StartTrial`
  ///    with the regular price — Meta's Purchase needs a positive amount.
  ///  • amount > 0 → standard Purchase (`fb_mobile_purchase`).
  static Future<void> logPurchase({
    required String planId,
    required double amount,
    required double regularPrice,
    required String currency,
  }) async {
    try {
      final code = currency.trim().toUpperCase();
      final validCurrency = code.length == 3 ? code : 'USD';
      final params = <String, dynamic>{
        'plan_id': planId,
        'source': purchaseSource,
      };

      if (amount <= 0) {
        await _sdk.logStartTrial(
          price: regularPrice,
          currency: validCurrency,
          orderId: planId,
          parameters: params,
        );
        if (kDebugMode) {
          debugPrint(
            '📘 [Meta] StartTrial price=$regularPrice $validCurrency '
            'plan=$planId',
          );
        }
        return;
      }

      await _sdk.logPurchase(
        amount: amount,
        currency: validCurrency,
        parameters: params,
      );
      if (kDebugMode) {
        debugPrint(
          '📘 [Meta] Purchase amount=$amount $validCurrency plan=$planId',
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('📘 [Meta] purchase event failed: $e');
    }
  }
}
