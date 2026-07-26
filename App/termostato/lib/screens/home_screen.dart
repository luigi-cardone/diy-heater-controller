import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: PageCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            const SimplePageTitle(title: 'Home', subtitle: 'Device is ready to control'),
            const SizedBox(height: 20),
            Text('Bluetooth connected: Yes', style: AppTextStyles.smallRegular),
            const SizedBox(height: 8),
            Text('Token: Not available', style: AppTextStyles.smallRegular),
            const SizedBox(height: 24),
            const StatusToggleCard(isOn: false, subtitle: 'Waiting for wifi token'),
            const SizedBox(height: 20),
            const DayTabRow(days: ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'], activeIndex: 0),
            const SizedBox(height: 20),
            TimerCard(start: '08:00', subtitle: 'until 11:00', active: true, onTap: () => Navigator.pushNamed(context, '/edit-timer')),
            const SizedBox(height: 16),
            TimerCard(start: '15:00', subtitle: 'until 16:30', active: false, onTap: () => Navigator.pushNamed(context, '/edit-timer')),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Refresh status',
              onPressed: () {},
            ),
            const SizedBox(height: 24),
            FloatingAddButton(onPressed: () => Navigator.pushNamed(context, '/add-timer')),
          ],
        ),
      ),
    );
  }
}
