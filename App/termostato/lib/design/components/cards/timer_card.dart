import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class TimerCard extends StatelessWidget {
  final String start;
  final String subtitle;
  final bool active;
  final VoidCallback? onTap;
  const TimerCard({super.key, required this.start, required this.subtitle, this.active = true, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 360,
        height: 89,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.yellowLight,
          borderRadius: BorderRadius.circular(45),
        ),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(start, style: AppTextStyles.bigMedium),
                    Text(subtitle, style: AppTextStyles.labelRegular),
                  ],
                ),
              ),
            ),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.black, width: 4),
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  width: 28,
                  height: 28,
                  margin: const EdgeInsets.only(right: 4),
                  decoration: BoxDecoration(
                    color: active ? AppColors.red : AppColors.grey,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.black, width: 4),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
