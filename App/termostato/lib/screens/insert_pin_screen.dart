import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../logic/device_api.dart';
import '../logic/device_discovery.dart';
import '../logic/device_session.dart';

class InsertPinScreen extends StatefulWidget {
  final SessionController session;

  const InsertPinScreen({super.key, required this.session});

  @override
  State<InsertPinScreen> createState() => _InsertPinScreenState();
}

class _InsertPinScreenState extends State<InsertPinScreen> {
  final TextEditingController _pinController = TextEditingController();

  String? _fieldError;
  String? _apiError;
  bool _sending = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() {
      _sending = true;
      _fieldError = null;
      _apiError = null;
    });

    final pin = _pinController.text;
    if (pin.length != 6) {
      setState(() {
        _fieldError = 'Enter a 6-digit PIN';
        _sending = false;
      });
      return;
    }

    // This screen has no BLE device and no prior session to pull a MAC
    // from, so there's nothing to match discovery replies against —
    // unlike WifiScreen, which discovers by the MAC it just received
    // over BLE. discoverAll() returns every device that answers, which
    // is unambiguous with a single unit on the network but can't tell
    // multiple units apart. If that's a real scenario, this needs a
    // picker UI instead of just taking the first reply.
    final found = await DeviceDiscovery().discoverAll();

    if (!mounted) return;

    if (found.isEmpty) {
      setState(() {
        _apiError = 'Device not found on this network';
        _sending = false;
      });
      return;
    }

    final device = found.first;

    await widget.session.save(
      DeviceCredentials(ip: device.ip, token: pin, mac: device.mac),
    );
    final result = await DeviceApi(widget.session).get('/status');
    debugPrint(result.errorMessage);
    if (!mounted) return;

    if (result.success) {
      Navigator.pushNamed(context, '/home');
    } else {
      await widget.session.clear();
      setState(() {
        _apiError = "Wrong PIN";
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, String>?;
    final bool modification = args?['modification'] == 'true';
    debugPrint('modification is ${modification ? 'True' : 'False'}');
    debugPrint(args.toString());
    return PageShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          const Flexible(
            flex: 2,
            child: SimplePageTitle(
              title: 'Security',
              subtitle: 'Set a security pin to use the device',
            ),
          ),
          Flexible(
            flex: 6,
            child: PageCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 30.w,
                    children: [
                      PinInputRow(
                        title: 'Insert PIN',
                        controller: _pinController,
                        onChanged: (_) => setState(() {
                          _fieldError = null;
                          _apiError = null;
                        }),
                        hasError: _apiError != null || _fieldError != null,
                        errorText: _apiError ?? _fieldError,
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 10.w,
                    children: [
                      PrimaryButton(
                        label: _sending ? 'Waiting...' : 'Send',
                        onPressed: _sending ? null : _connect,
                      ),
                      PrimaryButton(
                        isVariant: true,
                        label: 'Cancel',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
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