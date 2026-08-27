import 'dart:async';

import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';
import 'package:termostato_app/design/components/layout/concentric_icon_badge.dart';

import '../logic/bluetooth_connection_logic.dart';
import '../logic/device_session.dart';
import 'wifi_screen.dart';

class ActivateBluetoothScreen extends StatefulWidget {
  final SessionController session;

  const ActivateBluetoothScreen({super.key, required this.session});

  @override
  State<ActivateBluetoothScreen> createState() =>
      _ActivateBluetoothScreenState();
}

class _ActivateBluetoothScreenState extends State<ActivateBluetoothScreen> {
  final logic = BluetoothConnectionLogic();
  BleConnectStatus? status;
  StreamSubscription<BleConnectStatus>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = logic.statusStream.listen((s) => setState(() => status = s));
    _initialize();
  }

  Future<void> _initialize() async {
    if (!await logic.requestPermissions()) return;
    if (!await logic.ensureBluetoothEnabled()) return;
    final device = await logic.connect();
    if (device != null && mounted) {
      Navigator.pushReplacementNamed(
        context,
        '/wifi',
        arguments: WifiScreenArgs(device: device),
      );
    }
  }

  void _cancel() {
    logic.stopScanning();
  }

  @override
  void dispose() {
    _sub?.cancel();
    logic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Flexible(
            flex: 2,
            child: SimplePageTitle(
              title: 'Connect device',
              subtitle: _subtitleFor(status),
            ),
          ),
          Flexible(
            flex: 6,
            child: PageCard(
              child: const ConcentricIconBadge(
                assetPath: 'assets/blt_icon.png',
              ),
            ),
          ),
          if (status == BleConnectStatus.permissionsPermanentlyDenied)
            TextButton(
              onPressed: logic.openSettings,
              child: const Text('Open settings'),
            ),
          if (status == BleConnectStatus.permissionsDenied ||
              status == BleConnectStatus.error)
            TextButton(
              onPressed: _initialize,
              child: const Text('Retry'),
            ),
          // Fixed: connect() scans indefinitely in a loop until a device is
          // found or stopScanning() is called, but there was previously no
          // way to interrupt that from the UI once permissions/Bluetooth
          // were already OK — the user was stuck until a device showed up.
          if (status == BleConnectStatus.scanning)
            TextButton(
              onPressed: _cancel,
              child: const Text('Cancel'),
            ),
        ],
      ),
    );
  }

  String _subtitleFor(BleConnectStatus? s) {
    switch (s) {
      case BleConnectStatus.permissionsDenied:
        return 'Permissions were denied. Please try again.';
      case BleConnectStatus.permissionsPermanentlyDenied:
        return 'Enable Bluetooth & location permissions in Settings.';
      case BleConnectStatus.waitingForBluetoothOn:
        return 'Turn on Bluetooth to continue';
      case BleConnectStatus.scanning:
        return 'Looking for your device…';
      case BleConnectStatus.connecting:
        return 'Connecting…';
      case BleConnectStatus.connected:
        return 'Connected!';
      case BleConnectStatus.error:
        return 'Something went wrong. Please try again.';
      default:
        return 'Turn on Bluetooth and start the connection';
    }
  }
}