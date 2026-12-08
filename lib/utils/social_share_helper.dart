import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../constant/app_constant.dart';
import '../constant/app_strings.dart';
import 'app_toast.dart';
import 'share_helper.dart';

enum SocialApp { instagram, facebook, whatsapp }

extension SocialAppInfo on SocialApp {
  String get label {
    switch (this) {
      case SocialApp.instagram:
        return 'Instagram';
      case SocialApp.facebook:
        return 'Facebook';
      case SocialApp.whatsapp:
        return 'WhatsApp';
    }
  }

  /// Android packages, in order of preference.
  List<String> get androidPackages {
    switch (this) {
      case SocialApp.instagram:
        return const ['com.instagram.android'];
      case SocialApp.facebook:
        return const ['com.facebook.katana'];
      case SocialApp.whatsapp:
        return const ['com.whatsapp', 'com.whatsapp.w4b'];
    }
  }
}

/// Shares a local file straight into Instagram / Facebook / WhatsApp.
///
/// Android opens the chosen app directly. On iOS there is no public API for
/// that with a file, so the system share sheet opens (the apps are listed
/// there).
class SocialShareHelper {
  SocialShareHelper._();

  static const MethodChannel _channel = MethodChannel(
    'com.aibirthdayphoto/social_share',
  );

  static Future<void> shareToApp({
    required SocialApp app,
    required String path,
    required bool isVideo,
    String? text,
  }) async {
    if (ShareHelper.isSharing) return;
    // Feature message (or the app line) + the app link.
    final message = shareTextWithLink(text);
    if (path.isEmpty || !File(path).existsSync()) {
      AppToast.showError(AppStrings.fileNotFound);
      return;
    }

    if (!Platform.isAndroid) {
      await ShareHelper.shareFiles(files: [XFile(path)], text: message);
      return;
    }

    try {
      final status = await _channel.invokeMethod<String>('shareToApp', {
        'path': path,
        'packages': app.androidPackages,
        'mime': isVideo ? 'video/*' : 'image/*',
        'text': message,
      });
      if (status == 'not_installed') {
        AppToast.showError(AppStrings.appNotInstalled(app.label));
      } else if (status != 'ok') {
        AppToast.showError(AppStrings.failedToShare);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Social share error: $e');
      AppToast.showError(AppStrings.failedToShare);
    }
  }
}
