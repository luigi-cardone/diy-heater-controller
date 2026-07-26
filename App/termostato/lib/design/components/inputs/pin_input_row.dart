import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class PinInputRow extends StatelessWidget {
  final String title;
  final bool hasError;
  final String? errorText;
  const PinInputRow({super.key, required this.title, this.hasError = false, this.errorText});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.smallBold.copyWith(color: hasError ? AppColors.red : AppColors.black)),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            6,
            (index) => Container(
              width: 45,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.white,
                border: Border.all(color: hasError ? AppColors.red : AppColors.black, width: 4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 8),
          Text(errorText!, style: AppTextStyles.smallRegular.copyWith(color: AppColors.red)),
        ]
      ],
    );
  }
}
