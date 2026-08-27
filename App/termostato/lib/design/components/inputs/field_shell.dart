import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class FieldShell extends StatelessWidget {
  final Widget child;
  final String label;
  final Color borderColor;

  const FieldShell({super.key, required this.child, required this.label, this.borderColor = AppColors.black});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 15.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: borderColor, width: 4.w),
        borderRadius: BorderRadius.circular(15.r),
      ),
      child: child,
    );
  }
}
