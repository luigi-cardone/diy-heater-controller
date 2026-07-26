import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class DayTabRow extends StatelessWidget {
  final List<String> days;
  final int activeIndex;
  const DayTabRow({super.key, required this.days, this.activeIndex = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.yellow,
        border: const Border(bottom: BorderSide(color: AppColors.red, width: 4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: days
            .asMap()
            .entries
            .map(
              (entry) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: entry.key == activeIndex ? AppColors.red : AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  entry.value,
                  style: AppTextStyles.mediumBold.copyWith(color: entry.key == activeIndex ? AppColors.white : AppColors.black),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
