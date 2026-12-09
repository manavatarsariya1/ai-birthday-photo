import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../services/generation_inbox.dart';
import '../../services/generation_notification.dart';
import '../../theme/app_colors.dart';
import '../../utils/common_text.dart';

/// Home card while creations are being made in the background:
/// "Creating your birthday video…" or "Creating 3 creations…".
class ActiveGenerationsCard extends StatelessWidget {
  final EdgeInsetsGeometry padding;

  const ActiveGenerationsCard({super.key, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final jobs = GenerationInbox.activeJobs;
      if (jobs.isEmpty) return const SizedBox.shrink();
      final title = jobs.length == 1
          ? jobs.first.runTitle
          : GenerationNotification.manyTitle(
              GenerationNotification.manyTitleTemplate,
              jobs.length,
            );
      return Padding(
        padding: padding,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
          decoration: BoxDecoration(
            color: AppColors.primaryPink.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: AppColors.primaryPink.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 22.r,
                height: 22.r,
                child: const CircularProgressIndicator(
                  color: AppColors.primaryPink,
                  strokeWidth: 2.4,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CommonText.text(
                      title: title,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      textColor: AppColors.blackColor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    CommonText.text(
                      title: jobs.first.runBody,
                      fontSize: 11.5,
                      textColor: AppColors.blackColor.withValues(alpha: 0.6),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
