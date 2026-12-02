import 'package:flutter/foundation.dart';

/// Debug-only ad diagnostics. Silent in release / production builds.
/// Filter logcat (debug): `[AD]`
class AdsLogger {
  AdsLogger._();

  static void config({
    required String placement,
    required String remoteKey,
    required bool found,
    required String adType,
    String secondaryType = '',
  }) {
    _box('⚙️ FIREBASE CONFIG', [
      'placement : $placement',
      'rc_key    : $remoteKey (${found ? 'FOUND' : 'NOT FOUND'})',
      'adsType   : ${adType.isEmpty ? 'NOT SET' : adType}',
      if (secondaryType.isNotEmpty) 'secondary : $secondaryType',
    ]);
  }

  static void request({
    required String placement,
    required String format,
    required String unitId,
  }) {
    _box('📤 REQUEST', [
      'placement : $placement',
      'format    : $format',
      'unit      : $unitId',
      '→ sending to AdMob…',
    ]);
  }

  static void matched({
    required String placement,
    required String format,
    required String unitId,
    String source = '',
  }) {
    _box('✅ MATCHED / FILL', [
      'placement : $placement',
      'format    : $format',
      'unit      : $unitId',
      if (source.isNotEmpty) 'source    : $source',
      '→ AdMob returned an ad',
    ]);
  }

  static void loaded({required String placement, required String format}) {
    _box('📦 LOADED', [
      'placement : $placement',
      'format    : $format',
      '→ ready to show',
    ]);
  }

  static void failed({
    required String placement,
    required String format,
    required String reason,
  }) {
    final noFill = _isNoFill(reason);
    _box(noFill ? '🚫 NO FILL' : '❌ FAILED', [
      'placement : $placement',
      'format    : ${format.isEmpty ? '—' : format}',
      'reason    : ${reason.isEmpty ? 'unknown' : reason}',
      noFill ? '→ AdMob did not give an ad' : '→ load/show failed',
    ]);
  }

  static void shown({required String placement, required String format}) {
    _box('📺 SHOW', [
      'placement : $placement',
      'format    : ${format.isEmpty ? '—' : format}',
      '→ ad visible on screen',
    ]);
  }

  static void click({
    required String placement,
    required String format,
    String unitId = '',
  }) {
    _box('👆 CLICK', [
      'placement : $placement',
      'format    : ${format.isEmpty ? '—' : format}',
      if (unitId.isNotEmpty) 'unit      : $unitId',
    ]);
  }

  static void dismiss({required String placement, required String format}) {
    _box('🚪 DISMISS / CLOSE', [
      'placement : $placement',
      'format    : ${format.isEmpty ? '—' : format}',
    ]);
  }

  static void paid({
    required String placement,
    required String format,
    required double revenue,
    required String currency,
    String unitId = '',
  }) {
    _box('💰 PAID / REVENUE', [
      'placement : $placement',
      'format    : $format',
      'value     : $revenue $currency',
      if (unitId.isNotEmpty) 'unit      : $unitId',
    ]);
  }

  static bool _isNoFill(String reason) {
    final r = reason.toLowerCase();
    return r.contains('no fill') ||
        r.contains('nofill') ||
        r.contains('error code: 3') ||
        r.contains('errorcode: 3') ||
        r.contains('code: 3') ||
        r.contains('code=3');
  }

  static void _box(String title, List<String> lines) {
    if (!kDebugMode) return;
    const bar = '════════════════════════════════════════';
    debugPrint('');
    debugPrint('[AD] ╔$bar');
    debugPrint('[AD] ║ $title');
    debugPrint('[AD] ╟$bar');
    for (final line in lines) {
      debugPrint('[AD] ║ $line');
    }
    debugPrint('[AD] ╚$bar');
  }
}
