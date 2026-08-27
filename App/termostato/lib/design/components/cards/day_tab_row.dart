import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class DayTabRow extends StatelessWidget {
  final List<String> days;
  final int activeIndex;
  final void Function(int) onActivateDay;
  const DayTabRow({super.key, required this.days, this.activeIndex = 0, required this.onActivateDay});

  @override
  Widget build(BuildContext context) {
    return Container(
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
              (entry) => GestureDetector(
                onTap: () => onActivateDay(entry.key),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                  decoration: BoxDecoration(
                    color: entry.key == activeIndex ? AppColors.red : AppColors.yellow,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(10),
                      topRight: Radius.circular(10)
                    ),
                  ),
                  child: Text(
                    entry.value,
                    style: AppTextStyles.mediumBold.copyWith(color: entry.key == activeIndex ? AppColors.white : AppColors.black),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
