import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const SecondaryButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 137,
      height: 62,
      decoration: BoxDecoration(
        color: AppColors.grey,
        border: Border.all(color: AppColors.black, width: 4),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TextButton(
        onPressed: onPressed,
        child: Text(label, style: AppTextStyles.labelRegular.copyWith(color: AppColors.white)),
      ),
    );
  }
}
