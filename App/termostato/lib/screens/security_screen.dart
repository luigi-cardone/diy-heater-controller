import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';

class SecurityScreen extends StatelessWidget {
  final bool pinError;
  final bool confirmError;
  const SecurityScreen({super.key, this.pinError = false, this.confirmError = false});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: PageCard(
        child: Column(
          children: [
            const SimplePageTitle(
              title: 'Security',
              subtitle: 'Set a security pin to use the device',
            ),
            const SizedBox(height: 30),
            PinInputRow(
              title: pinError ? 'Set new PIN - Wrong password' : 'Set new PIN',
              hasError: pinError,
              errorText: pinError ? 'The pin must be 6 digits' : null,
            ),
            const SizedBox(height: 20),
            PinInputRow(
              title: confirmError ? 'Confirm PIN - PINs are not matching' : 'Confirm PIN',
              hasError: confirmError,
              errorText: confirmError ? 'The PINs do not match' : null,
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
