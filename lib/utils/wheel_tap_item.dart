import 'package:flutter/widgets.dart';

/// Wraps one item of a `ListWheelScrollView` so tapping it scrolls the wheel
/// to that item (which then becomes the selected value through the wheel's
/// `onSelectedItemChanged`). Used by every date / month / year / time
/// picker in the app.
class WheelTapItem extends StatelessWidget {
  const WheelTapItem({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
  });

  final FixedExtentScrollController controller;
  final int index;
  final Widget child;

  static const Duration _duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!controller.hasClients || controller.selectedItem == index) return;
        controller.animateToItem(
          index,
          duration: _duration,
          curve: Curves.easeOutCubic,
        );
      },
      child: child,
    );
  }
}
