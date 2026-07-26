import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';
import 'package:termostato_app/design/theme.dart';

class EditTimerScreen extends StatelessWidget {
  const EditTimerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: PageCard(
        child: Column(
          children: [
            const SimplePageTitle(title: 'Edit timer', subtitle: ''),
            const SizedBox(height: 30),
            Text('Timer set from', style: AppTextStyles.smallRegular),
            const SizedBox(height: 10),
            const TimeSelectionCard(hours: '18', minutes: '00'),
            const SizedBox(height: 20),
            Text('Until', style: AppTextStyles.smallRegular),
            const SizedBox(height: 10),
            const TimeSelectionCard(hours: '22', minutes: '00'),
            const SizedBox(height: 30),
            CardActionBar(
              onCancel: () => Navigator.pop(context),
              onDone: () => Navigator.pop(context),
            )
          ],
        ),
      ),
    );
  }
}
