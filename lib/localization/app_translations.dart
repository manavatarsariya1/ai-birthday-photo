import 'dart:ui';

import 'package:get/get.dart';

import 'languages/afrikaans.dart' as afrikaans;
import 'languages/arabic.dart' as arabic;
import 'languages/bengali.dart' as bengali;
import 'languages/bulgarian.dart' as bulgarian;
import 'languages/chinese.dart' as chinese;
import 'languages/dutch.dart' as dutch;
import 'languages/english.dart' as english;
import 'languages/english_ca.dart' as english_ca;
import 'languages/english_gb.dart' as english_gb;
import 'languages/filipino.dart' as filipino;
import 'languages/french.dart' as french;
import 'languages/german.dart' as german;
import 'languages/gujarati.dart' as gujarati;
import 'languages/hindi.dart' as hindi;
import 'languages/indonesian.dart' as indonesian;
import 'languages/italian.dart' as italian;
import 'languages/japanese.dart' as japanese;
import 'languages/kannada.dart' as kannada;
import 'languages/kazakh.dart' as kazakh;
import 'languages/korean.dart' as korean;
import 'languages/malay.dart' as malay;
import 'languages/malayalam.dart' as malayalam;
import 'languages/marathi.dart' as marathi;
import 'languages/nepali.dart' as nepali;
import 'languages/polish.dart' as polish;
import 'languages/portuguese_br.dart' as portuguese_br;
import 'languages/portuguese_pt.dart' as portuguese_pt;
import 'languages/punjabi.dart' as punjabi;
import 'languages/russian.dart' as russian;
import 'languages/spanish.dart' as spanish;
import 'languages/tamil.dart' as tamil;
import 'languages/telugu.dart' as telugu;
import 'languages/thai.dart' as thai;
import 'languages/turkish.dart' as turkish;
import 'languages/ukrainian.dart' as ukrainian;
import 'languages/uzbek.dart' as uzbek;
import 'languages/vietnamese.dart' as vietnamese;

/// All app languages.
///
/// App language codes are lowercase (`gu`, `pt_pt`, `en_gb`) — the same
/// codes the Language screen, Remote Config `list_language` and the saved
/// preference use. Regional ones become a real [Locale] with a country
/// (`pt_pt` → `Locale('pt', 'PT')`, map key `pt_PT`), which is what GetX
/// needs to pick the right map. Use [localeFor] / [codeOf] to convert.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => _keys;

  // 'en' must stay first: an unknown English region (en_US, en_AU…) falls
  // back to the first map whose language is 'en'.
  static final Map<String, Map<String, String>> _keys = {
    'en': _withGetxPlaceholders(english.en),
    'en_GB': _withGetxPlaceholders(english_gb.enGb),
    'en_CA': _withGetxPlaceholders(english_ca.enCa),
    'hi': _withGetxPlaceholders(hindi.hi),
    'gu': _withGetxPlaceholders(gujarati.gu),
    'mr': _withGetxPlaceholders(marathi.mr),
    'ta': _withGetxPlaceholders(tamil.ta),
    'te': _withGetxPlaceholders(telugu.te),
    'kn': _withGetxPlaceholders(kannada.kn),
    'ml': _withGetxPlaceholders(malayalam.ml),
    'pa': _withGetxPlaceholders(punjabi.pa),
    'ne': _withGetxPlaceholders(nepali.ne),
    'bn': _withGetxPlaceholders(bengali.bn),
    'es': _withGetxPlaceholders(spanish.es),
    'fr': _withGetxPlaceholders(french.fr),
    'pt_PT': _withGetxPlaceholders(portuguese_pt.ptPt),
    'pt_BR': _withGetxPlaceholders(portuguese_br.ptBr),
    'ru': _withGetxPlaceholders(russian.ru),
    'zh': _withGetxPlaceholders(chinese.zh),
    'ja': _withGetxPlaceholders(japanese.ja),
    'ko': _withGetxPlaceholders(korean.ko),
    'de': _withGetxPlaceholders(german.de),
    'it': _withGetxPlaceholders(italian.it),
    'tr': _withGetxPlaceholders(turkish.tr),
    'ar': _withGetxPlaceholders(arabic.ar),
    'id': _withGetxPlaceholders(indonesian.id),
    'vi': _withGetxPlaceholders(vietnamese.vi),
    'th': _withGetxPlaceholders(thai.th),
    'fil': _withGetxPlaceholders(filipino.fil),
    'ms': _withGetxPlaceholders(malay.ms),
    'nl': _withGetxPlaceholders(dutch.nl),
    'pl': _withGetxPlaceholders(polish.pl),
    'uk': _withGetxPlaceholders(ukrainian.uk),
    'bg': _withGetxPlaceholders(bulgarian.bg),
    'kk': _withGetxPlaceholders(kazakh.kk),
    'uz': _withGetxPlaceholders(uzbek.uz),
    'af': _withGetxPlaceholders(afrikaans.af),
  };

  /// App code → Locale: `gu` → `Locale('gu')`, `pt_pt` → `Locale('pt', 'PT')`.
  static Locale localeFor(String code) {
    final parts = code.trim().split(RegExp('[_-]'));
    final lang = parts.first.toLowerCase();
    if (parts.length > 1 && parts[1].isNotEmpty) {
      return Locale(lang, parts[1].toUpperCase());
    }
    return Locale(lang);
  }

  /// Map key for an app code: `pt_pt` → `pt_PT`, `gu` → `gu`.
  static String keyFor(String code) {
    final l = localeFor(code);
    return l.countryCode == null
        ? l.languageCode
        : '${l.languageCode}_${l.countryCode}';
  }

  /// True when the app has a translation for this app code.
  static bool isSupported(String code) => _keys.containsKey(keyFor(code));

  /// Current locale → app code. Keeps the region only when that regional
  /// language exists (`pt_PT` → `pt_pt`, `en_US` → `en`).
  static String codeOf(Locale? locale) {
    if (locale == null) return 'en';
    final country = locale.countryCode;
    if (country != null &&
        _keys.containsKey('${locale.languageCode}_$country')) {
      return '${locale.languageCode}_${country.toLowerCase()}';
    }
    return locale.languageCode;
  }

  static final RegExp _bracePlaceholder = RegExp(r'\{(\w+)\}');

  /// The language files write placeholders as `{name}`, but GetX's
  /// `trParams` only replaces `@name`. Convert them once here so every
  /// `'key'.trParams({'name': value})` call fills in the value.
  static Map<String, String> _withGetxPlaceholders(Map<String, String> map) {
    return map.map(
      (key, value) => MapEntry(
        key,
        value.replaceAllMapped(_bracePlaceholder, (m) => '@${m[1]}'),
      ),
    );
  }
}
