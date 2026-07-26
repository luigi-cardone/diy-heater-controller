import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class SimplePageTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const SimplePageTitle({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50),
      child: Column(
        children: [
          Text(title, style: AppTextStyles.bigMedium),
          const SizedBox(height: 10),
          Text(subtitle, style: AppTextStyles.smallRegular.copyWith(fontWeight: FontWeight.w300, fontSize: 14), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
