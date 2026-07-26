import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class FloatingAddButton extends StatelessWidget {
  final VoidCallback onPressed;
  const FloatingAddButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          color: AppColors.red,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: AppColors.black, width: 4),
        ),
        child: IconButton(
          onPressed: onPressed,
          icon: const Icon(Icons.add, color: AppColors.white, size: 32),
        ),
      ),
    );
  }
}
