import 'package:get/get.dart';

import 'languages/english.dart' as english;
import 'languages/hindi.dart' as hindi;
import 'languages/spanish.dart' as spanish;
import 'languages/french.dart' as french;
import 'languages/german.dart' as german;
import 'languages/arabic.dart' as arabic;
import 'languages/russian.dart' as russian;
import 'languages/korean.dart' as korean;
import 'languages/vietnamese.dart' as vietnamese;
import 'languages/filipino.dart' as filipino;

class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => _keys;

  static final Map<String, Map<String, String>> _keys = {
    'en': _withGetxPlaceholders(english.en),
    'hi': _withGetxPlaceholders(hindi.hi),
    'es': _withGetxPlaceholders(spanish.es),
    'fr': _withGetxPlaceholders(french.fr),
    'de': _withGetxPlaceholders(german.de),
    'ar': _withGetxPlaceholders(arabic.ar),
    'ru': _withGetxPlaceholders(russian.ru),
    'ko': _withGetxPlaceholders(korean.ko),
    'vi': _withGetxPlaceholders(vietnamese.vi),
    'fil': _withGetxPlaceholders(filipino.fil),
  };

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
