import 'package:flutter/material.dart';

import '../logic/device_api.dart';
import '../logic/device_session.dart';

/// Decides where to send the user on cold start:
///  - no saved session            -> pair over Bluetooth
///  - saved session, device OK    -> home
///  - saved session, device says  -> re-pair over Bluetooth (token is dead)
///    401
///  - saved session, unreachable  -> re-pair over Bluetooth (WiFi
///    (offline/network error)        provisioning needs an active BLE
///                                    link, so we can't go straight to
///                                    /wifi without one)
class StartupScreen extends StatefulWidget {
  final SessionController session;

  const StartupScreen({super.key, required this.session});

  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  @override
  void initState() {
    super.initState();
    _checkState();
  }

  Future<void> _checkState() async {
    await widget.session.load();
    if (!mounted) return;

    if (!widget.session.isReady) {
      debugPrint("BLUETOOTH");
      _go('/activate-bluetooth');
      return;
    }

    final result = await DeviceApi(widget.session).get('/status');
    if (!mounted) return;

    if (result.success) {
      _go('/home');
      return;
    }

    if (result.isUnauthorized) {
      // Token rejected by the device — the saved session is no longer
      // valid, so drop it rather than keep retrying with a dead token.
      await widget.session.clear();
    }

    // Every failure path (401, network error, device offline) needs a
    // fresh BLE pairing before WiFi credentials can be exchanged again —
    // there is no BLE device connected at this point in the flow, so
    // going directly to /wifi here (as before) would crash on the
    // non-null device argument that screen expects.
    _go('/activate-bluetooth');
  }

  void _go(String route) {
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}