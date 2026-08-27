import 'package:flutter/material.dart';
import 'package:termostato_app/design/app_components.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../logic/device_api.dart';
import '../logic/device_session.dart';

class SecurityScreen extends StatefulWidget {
  final SessionController session;

  const SecurityScreen({super.key, required this.session});

  @override
  State<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends State<SecurityScreen> {
  final TextEditingController _newPinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();

  // Split into two: `_fieldError` is validation feedback shown under the
  // Confirm PIN field (e.g. "PINs are not matching"); `_apiError` is
  // whatever the device/network returned and is always shown regardless
  // of whether the PIN fields currently match — previously both were the
  // same `_errorText`, and the field's display condition
  // (`newPin != confirmPin`) meant an API error set *after* validation
  // had already passed (PINs matching) was set but never rendered.
  String? _fieldError;
  String? _apiError;
  bool _sending = false;

  @override
  void dispose() {
    _newPinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() {
      _sending = true;
      _fieldError = null;
      _apiError = null;
    });

    final newPin = _newPinController.text;
    final confirmPin = _confirmPinController.text;
    if (newPin.length != 6 || confirmPin.length != 6 || newPin != confirmPin) {
      setState(() {
        _fieldError = newPin == confirmPin
            ? 'Enter a 6-digit PIN'
            : 'PINs are not matching';
        _sending = false;
      });
      return;
    }

    final result = await DeviceApi(
      widget.session,
    ).post('/setSecurityCode', {'code': newPin});

    if (!mounted) return;

    if (result.success) {
      // The device now expects the new PIN as the bearer token going
      // forward — updateToken keeps SessionController as the single
      // place that owns "what do we currently authenticate with".
      await widget.session.updateToken(newPin);
      if (!mounted) return;
      Navigator.pushNamed(context, '/home');
    } else {
      setState(() {
        _apiError = result.errorMessage;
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
                        title: 'Set new PIN',
                        controller: _newPinController,
                        onChanged: (_) => setState(() {
                          _fieldError = null;
                          _apiError = null;
                        }),
                      ),
                      PinInputRow(
                        title: 'Confirm PIN',
                        controller: _confirmPinController,
                        hasError: _fieldError != null,
                        errorText: _fieldError,
                        onChanged: (_) => setState(() {
                          _fieldError = null;
                          _apiError = null;
                        }),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    spacing: 10.w,
                    children: [
                      if (_apiError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            _apiError!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      PrimaryButton(
                        label: _sending ? 'Waiting...' : 'Set new PIN',
                        onPressed: _sending ? null : _connect,
                      ),
                      if (modification)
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
