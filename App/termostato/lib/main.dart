import 'package:flutter/material.dart';
import 'package:termostato_app/design/theme.dart';
import 'package:termostato_app/logic/device_session.dart';
import 'package:termostato_app/screens/activate_bluetooth_screen.dart';
import 'package:termostato_app/screens/home_screen.dart';
import 'package:termostato_app/screens/insert_pin_screen.dart';
import 'package:termostato_app/screens/security_screen.dart';
import 'package:termostato_app/screens/wifi_screen.dart';
import 'package:termostato_app/screens/startup_screen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
void main() {
  runApp(const TermostatoApp());
}

class TermostatoApp extends StatefulWidget {
  const TermostatoApp({super.key});

  @override
  State<TermostatoApp> createState() => _TermostatoAppState();
}

class _TermostatoAppState extends State<TermostatoApp> {
  late final SessionController session;

  @override
  void initState() {
    super.initState();
    session = SessionController();
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(430, 932),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) { 
        return MaterialApp(
        title: 'Termostato',
        theme: AppTheme.theme,
        initialRoute: '/startup',
        onGenerateRoute: (settings) {
  switch (settings.name) {
    case '/startup':
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => StartupScreen(session: session),
      );
    case '/activate-bluetooth':
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => ActivateBluetoothScreen(session: session),
      );
    case '/wifi':
      final args = settings.arguments;
      if (args is! WifiScreenArgs) {
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => ActivateBluetoothScreen(session: session),
        );
      }
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => WifiScreen(session: session, args: args),
      );
    case '/insert-pin':
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => InsertPinScreen(session: session));
    case '/security':
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => SecurityScreen(session: session),
      );
    case '/home':
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => HomeScreen(session: session,),
      );
    default:
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => StartupScreen(session: session),
      );
  }
},
      );
      }
    );
  }
}