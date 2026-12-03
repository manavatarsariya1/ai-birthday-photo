import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../theme/app_colors.dart';
import '../../../utils/common_text.dart';

/// Corner badge for template/asset `tag` from API (shown only when non-empty).
class TemplateTagBadge extends StatelessWidget {
  final String tag;

  const TemplateTagBadge({super.key, required this.tag});

  @override
  Widget build(BuildContext context) {
    final text = tag.trim();
    if (text.isEmpty) return const SizedBox.shrink();

    return Positioned(
      top: 8.h,
      left: 8.w,
      child: Container(
        constraints: BoxConstraints(maxWidth: 120.w),
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.blackColor.withValues(alpha: 0.18),
              blurRadius: 6.r,
              offset: Offset(0, 2.h),
            ),
          ],
        ),
        child: CommonText.text(
          title: text,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          textColor: AppColors.whiteColor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
