import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import 'common_text.dart';

/// Small pink "NEW" pill (ready sheet, Creations grid).
class NewBadge extends StatelessWidget {
  const NewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.5.h),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(999.r),
      ),
      child: CommonText.text(
        title: 'newBadge'.tr,
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        textColor: AppColors.whiteColor,
        letterSpacing: 0.4,
      ),
    );
  }
}

/// Pink round count (tabs, Home tool, Settings).
class CountBadge extends StatelessWidget {
  final int count;

  const CountBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: 17.r, minHeight: 17.r),
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primaryPink,
        borderRadius: BorderRadius.circular(999.r),
        border: Border.all(color: AppColors.whiteColor, width: 1.5.r),
      ),
      child: CommonText.text(
        title: count > 99 ? '99+' : '$count',
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        textColor: AppColors.whiteColor,
      ),
    );
  }
}
