import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constant/app_constant.dart';

/// Single entry-point for shares. Blocks repeat taps until the sheet flow
/// finishes (+ short cooldown), so one tap = one share sheet.
class ShareHelper {
  ShareHelper._();

  static bool _isSharing = false;

  static bool get isSharing => _isSharing;

  static Future<void> _runGuarded(Future<void> Function() action) async {
    if (_isSharing) return;
    _isSharing = true;
    try {
      await action();
    } finally {
      // share_plus can resolve as soon as the sheet opens on some platforms.
      await Future.delayed(const Duration(milliseconds: 900));
      _isSharing = false;
    }
  }

  static Future<void> shareText(String text) {
    return _runGuarded(() async {
      await SharePlus.instance.share(
        ShareParams(text: shareTextWithLink(text)),
      );
    });
  }

  static Future<void> shareFiles({required List<XFile> files, String? text}) {
    return _runGuarded(() async {
      await SharePlus.instance.share(
        ShareParams(
          files: files,
          // Every share carries a short message + the app link.
          text: shareTextWithLink(text),
        ),
      );
    });
  }

  /// Download [url] once, then share the local file. Falls back to [fallbackText].
  ///
  /// [processBytes] can burn a watermark (or otherwise transform) photo bytes
  /// before the share sheet opens. Ignored for empty / failed downloads.
  static Future<void> shareNetworkMedia({
    required String url,
    required bool isVideo,
    required String fallbackText,
    Future<Uint8List> Function(Uint8List bytes)? processBytes,
  }) {
    return _runGuarded(() async {
      if (url.isEmpty) {
        await SharePlus.instance.share(
          ShareParams(text: shareTextWithLink(fallbackText)),
        );
        return;
      }
      try {
        final res = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 60));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          final tempDir = await getTemporaryDirectory();
          final ext = isVideo ? 'mp4' : 'png';
          final mime = isVideo ? 'video/mp4' : 'image/png';
          final file = File(
            '${tempDir.path}/share_${DateTime.now().millisecondsSinceEpoch}.$ext',
          );
          var bytes = res.bodyBytes;
          if (!isVideo && processBytes != null) {
            bytes = await processBytes(bytes);
          }
          await file.writeAsBytes(bytes, flush: true);
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile(file.path, mimeType: mime, name: 'ai_birthday.$ext'),
              ],
              text: shareTextWithLink(),
            ),
          );
          return;
        }
        if (kDebugMode) {
          debugPrint(
            'ShareHelper: download failed status=${res.statusCode} url=$url',
          );
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('ShareHelper: shareNetworkMedia error: $e');
        }
      }
      await SharePlus.instance.share(
        ShareParams(text: shareTextWithLink(fallbackText)),
      );
    });
  }
}
