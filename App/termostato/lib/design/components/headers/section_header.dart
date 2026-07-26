import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool compact;

  const SectionHeader({super.key, required this.title, required this.subtitle, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(title, style: AppTextStyles.title, textAlign: TextAlign.center),
        const SizedBox(height: 10),
        Text(subtitle, style: AppTextStyles.smallRegular.copyWith(fontWeight: FontWeight.w300, fontSize: 14), textAlign: TextAlign.center),
        if (!compact) const SizedBox(height: 20),
      ],
    );
  }
}
