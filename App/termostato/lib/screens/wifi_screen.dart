import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:termostato_app/design/app_components.dart';

import '../logic/device_discovery.dart';
import '../logic/device_session.dart';
import '../logic/wifi_connection_logic.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Typed argument for the /wifi route, instead of casting
/// `ModalRoute.of(context)?.settings.arguments as BluetoothDevice?`.
/// A typed argument object fails loudly at the call site (compile error)
/// rather than crashing at runtime the first time this screen is reached
/// without a device attached.
class WifiScreenArgs {
  final BluetoothDevice device;
  const WifiScreenArgs({required this.device});
}

class WifiScreen extends StatefulWidget {
  final SessionController session;
  final WifiScreenArgs args;

  const WifiScreen({super.key, required this.session, required this.args});

  @override
  State<WifiScreen> createState() => _WifiScreenState();
}

class _WifiScreenState extends State<WifiScreen> {
  final _wifiLogic = WifiCredentialsLogic();
  final _discovery = DeviceDiscovery();
  final _passwordController = TextEditingController();

  List<String> _networks = [];
  String? _selectedNetwork;
  String? _errorText;

  bool _sending = false;
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    if (_wifiLogic.canScanNetworks) _loadNetworks();
  }

  Future<List<String>> _loadNetworks() async {
    debugPrint("SCANNING");
    if (_scanning || _sending) {
      return _networks;
    }

    setState(() => _scanning = true);

    try {
      final found = await _wifiLogic.scanNetworks();

      if (!mounted) {
        return found;
      }

      setState(() => _networks = found);

      return found;
    } finally {
      if (mounted) {
        setState(() => _scanning = false);
      }
      debugPrint("END SCAN");
    }
  }

  Future<void> _chooseNetwork() async {
    FocusScope.of(context).unfocus();
    if (!mounted) return;

    final selected = await showDialog<String>(
      context: context,
      builder: (context) => WifiSelectionDialog(
        choices: _networks,
        title: "Select WiFi",
        onRefresh: _loadNetworks,
      ),
    );

    if (selected != null) {
      setState(() {
        _selectedNetwork = selected;
        _errorText = null;
      });
    }
  }

  Future<void> _connect() async {
    setState(() {
      _sending = true;
      _errorText = null;
    });

    // sendWifiCredentials now returns the device's MAC address (received
    // over BLE right after we ACK the security token) instead of the
    // token itself — the token is still captured as a side effect on
    // _wifiLogic.securityToken.
    final mac = await _wifiLogic.sendWifiCredentials(
      device: widget.args.device,
      ssid: _selectedNetwork!,
      password: _passwordController.text.trim(),
    );

    if (!mounted) return;

    if (mac == null) {
      setState(() {
        _sending = false;
        _errorText = _wifiLogic.lastError ?? "Could not configure device";
      });
      return;
    }

    final token = _wifiLogic.securityToken;
    if (token == null) {
      // Shouldn't happen if we got a MAC back (MAC is sent after the
      // token in the BLE exchange), but guard rather than save a
      // half-populated session.
      setState(() {
        _sending = false;
        _errorText = "Could not configure device";
      });
      return;
    }

    // The device is now on the WiFi network and broadcasting replies to
    // discovery requests. Resolve its current IP via the MAC we just
    // received, rather than guessing a hostname.
    final found = await _discovery.discoverByMac(mac);

    if (!mounted) return;

    if (found == null) {
      setState(() {
        _sending = false;
        _errorText =
            "Paired, but couldn't find the device on this network yet. "
            "Try again.";
      });
      return;
    }

    await widget.session.save(
      DeviceCredentials(ip: found.ip, token: token, mac: mac),
    );

    if (!mounted) return;
    setState(() => _sending = false);
    Navigator.pushNamed(context, '/security');
  }

  @override
  void dispose() {
    _wifiLogic.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          const Flexible(
            flex: 2,
            child: SimplePageTitle(
              title: 'Wi-Fi',
              subtitle: 'Select the Wi-Fi of the house and the password',
            ),
          ),
          Flexible(
            flex: 6,
            child: PageCard(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 30.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.start,
                      spacing: 15.w,
                      children: [
                        InputSelectField(
                          label: 'Select the Wi-Fi',
                          value: _selectedNetwork ?? "Select Wi-Fi",
                          onTap: _chooseNetwork,
                        ),
                        InputTextField(
                          label: 'Insert password',
                          placeholder: 'Password',
                          controller: _passwordController,
                          obscureText: true,
                          keyboardType: TextInputType.visiblePassword,
                          errorText: _errorText,
                        ),
                      ],
                    ),
                  ),
                  PrimaryButton(
                    label: _sending ? "Connecting..." : "Connect",
                    onPressed: (_sending || _selectedNetwork == null)
                        ? null
                        : _connect,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}