import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:termostato_app/design/theme.dart';

class TimerCard extends StatelessWidget {
  final String start;
  final String subtitle;
  final bool active;
  final VoidCallback? onTap;
  final ValueChanged<bool>? onActiveChanged;

  const TimerCard({
    super.key,
    required this.start,
    required this.subtitle,
    this.active = true,
    this.onTap,
    this.onActiveChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 15.h),
        decoration: BoxDecoration(
          color: AppColors.yellowLight,
          borderRadius: BorderRadius.circular(45.r),
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(10.w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(start, style: AppTextStyles.bigMedium),
                    Text(subtitle, style: AppTextStyles.labelRegular),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: onActiveChanged == null
                  ? null
                  : () => onActiveChanged!(!active),
              icon: Image.asset(
                active ? "assets/toggle_on.png" : "assets/toggle_off.png",
                width: 48.w,
                height: 48.w,
              ),
            ),
          ],
        ),
      ),
    );
  }
}