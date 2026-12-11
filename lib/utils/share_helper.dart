import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import 'app_toast.dart';
import 'media_type_sniffer.dart';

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

  /// Downloads [url], then shares the file with [text] + the app link.
  /// The media is required: if it can't be downloaded nothing is shared
  /// and a "failed to share" toast shows.
  /// File extension and MIME type of a downloaded result, from its bytes
  /// first (then Content-Type / URL / the flow for videos).
  static (String, String) _typeOf({
    required List<int> bytes,
    String? contentType,
    required String url,
    required bool expectedVideo,
  }) {
    final head = bytes.length > 16 ? bytes.sublist(0, 16) : bytes;
    final video = MediaTypeSniffer.resultIsVideo(
      bytes: head,
      contentType: contentType,
      url: url,
      expectedVideo: expectedVideo,
    );
    if (video) {
      final isWebm =
          head.length >= 4 &&
          head[0] == 0x1A &&
          head[1] == 0x45 &&
          head[2] == 0xDF &&
          head[3] == 0xA3;
      return isWebm ? ('webm', 'video/webm') : ('mp4', 'video/mp4');
    }
    final ext = MediaTypeSniffer.imageExt(head);
    const mimes = {
      'jpg': 'image/jpeg',
      'webp': 'image/webp',
      'gif': 'image/gif',
      'png': 'image/png',
    };
    return (ext, mimes[ext] ?? 'image/png');
  }

  static Future<void> shareNetworkMedia({
    required String url,
    required bool isVideo,
    required String text,
  }) {
    return _runGuarded(() async {
      if (url.isEmpty) {
        AppToast.showInfo(AppStrings.failedToShare);
        return;
      }
      try {
        final res = await http
            .get(Uri.parse(url))
            .timeout(const Duration(seconds: 60));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          final tempDir = await getTemporaryDirectory();
          final bytes = res.bodyBytes;
          // Name / type from what the server really sent (webp, jpg, png,
          // mp4...), not from the flow: a wrong label (webp named .png)
          // breaks some apps.
          final (ext, mime) = _typeOf(
            bytes: bytes,
            contentType: res.headers['content-type'],
            url: url,
            expectedVideo: isVideo,
          );
          final file = File(
            '${tempDir.path}/share_${DateTime.now().millisecondsSinceEpoch}.$ext',
          );
          await file.writeAsBytes(bytes, flush: true);
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile(file.path, mimeType: mime, name: 'ai_birthday.$ext'),
              ],
              text: shareTextWithLink(text),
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
      AppToast.showInfo(AppStrings.failedToShare);
    });
  }
}
