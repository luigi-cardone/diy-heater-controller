import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';

class StatusToggleCard extends StatelessWidget {
  final bool isOn;
  final String subtitle;
  final VoidCallback? onToggle;

  const StatusToggleCard({
    super.key,
    required this.isOn,
    required this.subtitle,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    const groupBorderWidth = 4.0;
    const groupRadius = 15.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
      decoration: BoxDecoration(
        color: AppColors.yellowLight,
        borderRadius: BorderRadius.circular(30),
      ),
      child: GestureDetector(
        onTap: onToggle,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Rethought approach: rather than nesting a second border
            // inside this one and trying to make them occupy the same
            // pixels (which needs a negative margin — not allowed by
            // Container, see the assertion you hit), there is now only
            // ONE border for the whole group. The visual "boxed" look
            // for the active segment comes from its background color
            // plus the single divider line below, not from a second
            // border stacked on top of this one.
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.black,
                  width: groupBorderWidth,
                ),
                borderRadius: BorderRadius.circular(groupRadius),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isOn ? AppColors.red : AppColors.yellowLight,
                      borderRadius: BorderRadiusDirectional.only(
                        topStart: Radius.circular(10),
                        bottomStart: Radius.circular(10)
                        ),
                      border: Border(
                        right: BorderSide(
                          color: AppColors.black,
                          width: groupBorderWidth,
                        ),
                      ),
                    ),
                    child: Text(
                      'ON',
                      style: AppTextStyles.bigMedium
                          .copyWith(color: AppColors.white),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isOn ? AppColors.yellowLight : AppColors.grey,
                      borderRadius: BorderRadiusDirectional.only(
                        topEnd: Radius.circular(10),
                        bottomEnd: Radius.circular(10)
                        ),
                    ),
                    child: Text(
                      'OFF',
                      style: AppTextStyles.bigMedium
                          .copyWith(color: AppColors.white),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              subtitle,
              style: AppTextStyles.smallRegular.copyWith(color: AppColors.black),
            ),
          ],
        ),
      ),
    );
  }
}