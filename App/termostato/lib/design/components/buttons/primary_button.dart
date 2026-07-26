import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool expanded;
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.expanded = true});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: expanded ? double.infinity : null,
      height: 62,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          side: const BorderSide(color: AppColors.black, width: 4),
          textStyle: AppTextStyles.title.copyWith(color: AppColors.white),
        ),
        onPressed: onPressed,
        child: Text(label, style: AppTextStyles.title.copyWith(color: AppColors.white)),
      ),
    );
  }
}
