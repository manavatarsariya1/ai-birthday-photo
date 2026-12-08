import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import 'app_toast.dart';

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
          final ext = isVideo ? 'mp4' : 'png';
          final mime = isVideo ? 'video/mp4' : 'image/png';
          final file = File(
            '${tempDir.path}/share_${DateTime.now().millisecondsSinceEpoch}.$ext',
          );
          final bytes = res.bodyBytes;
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
