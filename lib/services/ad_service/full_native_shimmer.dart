import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shimmer/shimmer.dart';

/// Loading placeholder for the full-screen native ad
/// (`SplashFullNativeAdScreen`), same look as the measure app. One light sweep
/// runs over "bones" placed exactly where the real parts appear:
///
/// ```
///  [AD]                         [ Continue ]   ← screen top bar
///  ┌─────────────────────────────────────┐
///  │                                     │
///  │          media (big box)            │   ← splash_full_native_ad.xml
///  │                                     │
///  └─────────────────────────────────────┘
///  [icon]  headline ──────────────
///          sub text ─────────
///  [ ─────────── CTA button ─────────── ]
/// ```
class FullNativeLoadingShimmer extends StatelessWidget {
  const FullNativeLoadingShimmer({super.key});

  static const Color _boneColor = Color(0xFFE4E2DE);

  Widget _bone({double? width, double? height, double radius = 8}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _boneColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: const Color(0xFFE8E6E2),
      highlightColor: const Color(0xFFF7F6F3),
      period: const Duration(milliseconds: 1100),
      child: Column(
        children: [
          // Top bar — same padding / sizes as the real AD badge + Continue.
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            child: Row(
              children: [
                _bone(width: 30.w, height: 20.h, radius: 4.r),
                const Spacer(),
                _bone(width: 100.w, height: 36.h, radius: 22.r),
              ],
            ),
          ),
          // Ad area — same outer padding as the AdWidget, then the native
          // view's own padding (12 / 4 / 12 / 12) and its 44dp top row.
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 48, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Media (big box).
                    Expanded(child: _bone(radius: 16)),
                    const SizedBox(height: 14),
                    // Photo (app icon) + headline + sub text.
                    Row(
                      children: [
                        _bone(width: 52, height: 52, radius: 12),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _bone(
                                width: double.infinity,
                                height: 16,
                                radius: 4,
                              ),
                              const SizedBox(height: 8),
                              _bone(width: 160, height: 12, radius: 4),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // CTA button (52dp pill).
                    _bone(width: double.infinity, height: 52, radius: 26),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
