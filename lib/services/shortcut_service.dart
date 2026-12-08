import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/home/home_controller.dart';
import '../routes/app_routes.dart';
import '../utils/force_update_dialog.dart';

class ShortcutService {
  ShortcutService._();

  static const MethodChannel _channel = MethodChannel(
    'com.aibirthdayphoto/shortcuts',
  );
  static bool _initialized = false;
  static bool _handlingShortcut = false;

  static Future<String?> getInitialShortcut() async {
    try {
      return await _channel.invokeMethod<String>('getInitialShortcut');
    } catch (_) {
      return null;
    }
  }

  static Future<void> init() async {
    if (!_initialized) {
      _initialized = true;
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'onShortcutTapped') {
          final type = call.arguments as String?;
          if (type != null && type.isNotEmpty) {
            await _handleShortcut(type);
          }
        }
      });
    }

    try {
      final initial = await _channel.invokeMethod<String>('getInitialShortcut');
      if (initial != null && initial.isNotEmpty) {
        await _handleShortcut(initial);
      }
    } catch (_) {}
  }

  static Future<void> _handleShortcut(String type) async {
    if (_handlingShortcut) return;
    _handlingShortcut = true;
    try {
      // Warm-start shortcuts skip splash, so enforce update gate here too.
      final canContinue = await ForceUpdateDialog.checkAndPrompt();
      if (!canContinue) return;

      switch (type) {
        case 'uninstall_app':
          if (Get.currentRoute != AppRoutes.uninstallRetention) {
            Get.toNamed(AppRoutes.uninstallRetention);
          }
          break;
        case 'templates':
          if (Get.isRegistered<HomeController>()) {
            Get.find<HomeController>().selectedTabIndex.value = 1;
          }
          break;
        case 'reminders':
          if (Get.isRegistered<HomeController>()) {
            Get.find<HomeController>().selectedTabIndex.value = 2;
          }
          break;
      }
    } finally {
      _handlingShortcut = false;
    }
  }
}
