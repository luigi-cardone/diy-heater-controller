import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'package:termostato_app/screens/activate_bluetooth_screen.dart';
import 'package:termostato_app/screens/add_timer_screen.dart';
import 'package:termostato_app/screens/edit_timer_screen.dart';
import 'package:termostato_app/screens/home_screen.dart';
import 'package:termostato_app/screens/security_screen.dart';
import 'package:termostato_app/screens/wifi_screen.dart';

void main() {
  runApp(const TermostatoApp());
}

class TermostatoApp extends StatelessWidget {
  const TermostatoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Termostato',
      theme: AppTheme.theme,
      initialRoute: '/',
      routes: {
        '/': (context) => const ActivateBluetoothScreen()
      },
    );
  }
}
