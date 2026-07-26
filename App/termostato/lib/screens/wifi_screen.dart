import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';

class WifiScreen extends StatelessWidget {
  const WifiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: PageCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SimplePageTitle(
              title: 'Wi-Fi',
              subtitle: 'Select the Wi-Fi of the house and the password',
            ),
            const SizedBox(height: 30),
            Text('Looking for networks...', style: AppTextStyles.smallRegular),
            const SizedBox(height: 20),
            const Center(child: Text('No Wi-Fi networks available')),
            const SizedBox(height: 20),
            Text('Password', style: AppTextStyles.smallBold),
            const SizedBox(height: 10),
            FieldShell(
              label: 'Password',
              child: TextField(
                obscureText: true,
                decoration: const InputDecoration.collapsed(hintText: 'Enter password'),
              ),
            ),
            const SizedBox(height: 30),
            PrimaryButton(
              label: 'Connect',
              onPressed: () => Navigator.pushNamed(context, '/home'),
            ),
          ],
        ),
      ),
    );
  }
}
