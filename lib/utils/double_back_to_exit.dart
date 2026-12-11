import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'app_toast.dart';

class DoubleBackToExit extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const DoubleBackToExit({super.key, required this.child, this.enabled = true});

  @override
  State<DoubleBackToExit> createState() => _DoubleBackToExitState();
}

class _DoubleBackToExitState extends State<DoubleBackToExit> {
  DateTime? _lastBackPressTime;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPressTime == null ||
            now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
          _lastBackPressTime = now;
          AppToast.showInfo('pressBackAgainToExit'.tr);
        } else {
          SystemNavigator.pop();
        }
      },
      child: widget.child,
    );
  }
}
