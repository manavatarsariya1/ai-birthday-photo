import 'dart:collection';
import 'dart:typed_data';

/// In-memory last-frame cache for template preview videos.
/// Used so category revisits show a still frame instead of shimmer
/// while [VideoPlayerController] re-initializes.
class AppVideoFrameCache {
  AppVideoFrameCache._();

  static const int maxEntries = 120;
  static final LinkedHashMap<String, Uint8List> _frames =
      LinkedHashMap<String, Uint8List>();

  static Uint8List? get(String url) {
    if (url.isEmpty) return null;
    final bytes = _frames.remove(url);
    if (bytes == null) return null;
    // LRU: re-insert as most recently used.
    _frames[url] = bytes;
    return bytes;
  }

  static void put(String url, Uint8List bytes) {
    if (url.isEmpty || bytes.isEmpty) return;
    _frames.remove(url);
    _frames[url] = bytes;
    while (_frames.length > maxEntries) {
      _frames.remove(_frames.keys.first);
    }
  }

  static bool contains(String url) => _frames.containsKey(url);
}
