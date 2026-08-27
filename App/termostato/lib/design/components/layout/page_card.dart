import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class PageCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const PageCard({super.key, required this.child, this.padding = const EdgeInsets.all(20)});

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.yellow,
        border: Border.all(color: AppColors.black, width: 4),
        borderRadius: BorderRadius.circular(45),
      ),
      padding: padding,
      child: child,
    );
  }
}
