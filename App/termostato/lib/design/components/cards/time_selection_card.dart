import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class TimeSelectionCard extends StatelessWidget {
  final String hours;
  final String minutes;
  const TimeSelectionCard({super.key, required this.hours, required this.minutes});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      height: 120,
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(hours, style: AppTextStyles.huge),
          const SizedBox(width: 35),
          Container(width: 90, height: 2, color: AppColors.black),
          const SizedBox(width: 35),
          Text(minutes, style: AppTextStyles.huge),
        ],
      ),
    );
  }
}
