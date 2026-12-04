import 'package:get/get.dart';

extension TrFill on String {
  /// Translates this key and fills its placeholders.
  ///
  /// The language files write placeholders as `{name}`, but GetX's
  /// `trParams` only replaces `@name`, so we replace both forms here.
  String trFill(Map<String, String> params) {
    var text = tr;
    params.forEach((key, value) {
      text = text.replaceAll('{$key}', value).replaceAll('@$key', value);
    });
    return text;
  }
}
