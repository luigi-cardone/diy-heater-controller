import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'field_shell.dart';

class InputSelectField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  const InputSelectField({super.key, required this.label, required this.value, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: FieldShell(
        label: label,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(value, style: AppTextStyles.smallRegular),
            const Icon(Icons.keyboard_arrow_down, size: 24, color: AppColors.black),
          ],
        ),
      ),
    );
  }
}
