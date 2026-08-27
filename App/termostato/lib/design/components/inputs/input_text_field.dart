import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'field_shell.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class InputTextField extends StatelessWidget {
  final String label;
  final String placeholder;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? errorText;

  const InputTextField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          errorText == null? label : "$label - $errorText",
          style: AppTextStyles.smallBold.copyWith(color: errorText != null ? AppColors.red : AppColors.black),
        ),
        SizedBox(height: 10.w),
        FieldShell(
          label: placeholder,
          borderColor: errorText != null ? AppColors.red : AppColors.black,
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: AppTextStyles.labelRegular.copyWith(color: errorText != null ? AppColors.red : AppColors.black),
            decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
          ),
        ),
      ],
    );
  }
}
