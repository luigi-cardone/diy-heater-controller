import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class FieldShell extends StatelessWidget {
  final Widget child;
  final String label;
  final Color borderColor;

  const FieldShell({super.key, required this.child, required this.label, this.borderColor = AppColors.black});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: borderColor, width: 4),
        borderRadius: BorderRadius.circular(15),
      ),
      child: child,
    );
  }
}
