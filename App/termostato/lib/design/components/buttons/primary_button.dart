import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool expanded;
  final bool isVariant;
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.expanded = true, this.isVariant = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expanded ? double.infinity : null,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: isVariant? AppColors.grey : AppColors.red,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25.r)),
          side: BorderSide(color: AppColors.black, width: 4.w),
          textStyle: AppTextStyles.title.copyWith(color: AppColors.white),
          padding: EdgeInsets.symmetric(vertical: 20.w)
        ),
        onPressed: onPressed,
        child: Text(label, style: AppTextStyles.title.copyWith(color: AppColors.white)),
      ),
    );
  }
}
