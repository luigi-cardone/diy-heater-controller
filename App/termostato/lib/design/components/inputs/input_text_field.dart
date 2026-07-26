import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'field_shell.dart';

class InputTextField extends StatelessWidget {
  final String label;
  final String placeholder;
  final String? errorText;
  const InputTextField({super.key, required this.label, required this.placeholder, this.errorText});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.smallBold.copyWith(color: errorText != null ? AppColors.red : AppColors.black)),
        const SizedBox(height: 10),
        FieldShell(
          label: placeholder,
          borderColor: errorText != null ? AppColors.red : AppColors.black,
          child: Text(placeholder, style: AppTextStyles.smallRegular.copyWith(color: errorText != null ? AppColors.red : AppColors.black)),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 8),
          Text(errorText!, style: AppTextStyles.smallRegular.copyWith(color: AppColors.red)),
        ]
      ],
    );
  }
}
