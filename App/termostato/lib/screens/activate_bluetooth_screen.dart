import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';

class ActivateBluetoothScreen extends StatelessWidget {
  const ActivateBluetoothScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: Column(
        mainAxisSize: MainAxisSize.max,
        children: [
          const SimplePageTitle(title: 'Connect device', subtitle: 'Turn on Bluetooth and select the device'),
          const SizedBox(height: 30),
          PageCard(child: 
            Image.asset('assets/blt_icon.png', width: 180, height: 180)
          ),
          const SizedBox(height: 30)
        ]
        ),
    );
  }
}
//            const SimplePageTitle(title: 'Connect device', subtitle: 'Turn on Bluetooth and select the device'),
