import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class StatusToggleCard extends StatelessWidget {
  final bool isOn;
  final String subtitle;
  const StatusToggleCard({super.key, required this.isOn, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AppColors.red,
              border: Border.all(color: AppColors.black, width: 4),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isOn ? AppColors.red : AppColors.white,
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(11), right: Radius.circular(0)),
                  ),
                  child: Text('ON', style: AppTextStyles.bigMedium.copyWith(color: isOn ? AppColors.white : AppColors.black)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isOn ? AppColors.grey : AppColors.red,
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(0), right: Radius.circular(11)),
                  ),
                  child: Text('OFF', style: AppTextStyles.bigMedium.copyWith(color: isOn ? AppColors.white : AppColors.white)),
                ),
              ],
            ),
          ),
          Text(subtitle, style: AppTextStyles.smallRegular.copyWith(color: AppColors.black)),
        ],
      ),
    );
  }
}
