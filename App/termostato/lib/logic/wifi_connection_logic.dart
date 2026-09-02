import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:wifi_scan/wifi_scan.dart';
import 'package:permission_handler/permission_handler.dart';

import 'bluetooth_connection_logic.dart';

enum WifiCredentialsStatus {
  idle,
  scanningWifi,
  sendingCredentials,
  waitingForToken,
  tokenReceived,
  sendingAck,
  waitingForMac,
  done,
  error,
}

/// Handles Wi-Fi network scanning and sending Wi-Fi credentials to the
/// thermostat over BLE, then waits for the device's security token and,
/// after acknowledging it, the device's MAC address.
class WifiCredentialsLogic {
  static const writeCharacteristicUuid =
      "a1043a80-4c0b-4b92-a9ac-dbd249a00d40";
  static const tokenCharacteristicUuid =
      "f33d62f3-a657-41b4-acd1-31e1e1496b74";

  static const _serviceDiscoveryTimeout = Duration(seconds: 10);
  static const _tokenTimeout = Duration(seconds: 15);
  static const _macTimeout = Duration(seconds: 10);

  String? securityToken;

  /// The device's WiFi station MAC address, received right after we
  /// acknowledge the security token. Stable across DHCP lease renewals,
  /// unlike the IP the device happens to be assigned.
  String? macAddress;

  /// Human-readable reason the last operation failed. Set alongside
  /// [WifiCredentialsStatus.error] so the UI can show something useful
  /// instead of a generic message.
  String? lastError;

  final _statusController =
      StreamController<WifiCredentialsStatus>.broadcast();
  Stream<WifiCredentialsStatus> get statusStream => _statusController.stream;

  bool _permissionRequesting = false;
  bool _disposed = false;

  /// iOS can't enumerate nearby SSIDs — UI should fall back to manual entry.
  bool get canScanNetworks => !Platform.isIOS;

  void _emit(WifiCredentialsStatus status, [String? error]) {
    lastError = error;
    if (!_statusController.isClosed) _statusController.add(status);
  }

  Future<List<String>> scanNetworks() async {
    if (!canScanNetworks) return [];
    if (_permissionRequesting) return [];

    _emit(WifiCredentialsStatus.scanningWifi);
    _permissionRequesting = true;

    try {
      // Android requires precise location permission for Wi-Fi scanning.
      final location = await Permission.locationWhenInUse.request();
      if (!location.isGranted) {
        _emit(WifiCredentialsStatus.error, "Location permission denied");
        return [];
      }

      final can = await WiFiScan.instance.canStartScan(askPermissions: true);
      if (can != CanStartScan.yes) {
        _emit(WifiCredentialsStatus.error, "Wi-Fi scan unavailable ($can)");
        return [];
      }

      final started = await WiFiScan.instance.startScan();
      if (!started) {
        _emit(WifiCredentialsStatus.error, "Could not start Wi-Fi scan");
        return [];
      }

      final results = await WiFiScan.instance.getScannedResults();
      final ssids = results
          .map((ap) => ap.ssid)
          .where((ssid) => ssid.isNotEmpty)
          .toSet()
          .toList();

      _emit(WifiCredentialsStatus.idle);
      return ssids;
    } finally {
      _permissionRequesting = false;
    }
  }

  /// Writes "ssid;password" to the device, waits for the SecurityToken
  /// notification, sends an ACK, then waits for the device's MAC address
  /// notification before disconnecting.
  ///
  /// Returns the device's MAC address, or null (with [lastError] set) on
  /// failure. On success, [securityToken] and [macAddress] are both
  /// populated as a side effect for callers that need both values.
  Future<String?> sendWifiCredentials({
    required BluetoothDevice device,
    required String ssid,
    required String password,
  }) async {
    if (ssid.contains(';') || password.contains(';')) {
      _emit(
        WifiCredentialsStatus.error,
        "SSID and password can't contain the ';' character",
      );
      return null;
    }

    _emit(WifiCredentialsStatus.sendingCredentials);

    StreamSubscription<List<int>>? notifySub;

    try {
      final services =
          await device.discoverServices().timeout(_serviceDiscoveryTimeout);

      final service = services.firstWhere(
        (s) =>
            s.uuid.toString().toLowerCase() ==
            BluetoothConnectionLogic.serviceUuid.toLowerCase(),
        orElse: () => throw Exception('BLE service not found on device'),
      );

      final writeChar = service.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            writeCharacteristicUuid.toLowerCase(),
        orElse: () => throw Exception('Write characteristic not found'),
      );
      final tokenChar = service.characteristics.firstWhere(
        (c) =>
            c.uuid.toString().toLowerCase() ==
            tokenCharacteristicUuid.toLowerCase(),
        orElse: () => throw Exception('Token characteristic not found'),
      );

      // Subscribe BEFORE writing, so a fast response can't be missed. This
      // one subscription stays open for the whole exchange: the device
      // reuses this characteristic first for "TOKEN:..." and, after we
      // ACK it, for "MAC:...". We route on the prefix rather than
      // resubscribing, since a second setNotifyValue/listen cycle could
      // miss a fast MAC notification the same way the old code guarded
      // against for the token.
      _emit(WifiCredentialsStatus.waitingForToken);
      await tokenChar.setNotifyValue(true);

      final tokenCompleter = Completer<String>();
      final macCompleter = Completer<String>();

      notifySub = tokenChar.lastValueStream.listen((value) {
        if (value.isEmpty) return;
        final message = utf8.decode(value);

        if (message.startsWith('TOKEN:') && !tokenCompleter.isCompleted) {
          tokenCompleter.complete(message.replaceFirst('TOKEN:', ''));
        } else if (message.startsWith('MAC:') && !macCompleter.isCompleted) {
          macCompleter.complete(message.replaceFirst('MAC:', ''));
        }
      });

      final payload = utf8.encode('$ssid;$password');
      final useResponse = writeChar.properties.write;
      await writeChar.write(payload, withoutResponse: !useResponse);

      final cleanToken = await tokenCompleter.future.timeout(
        _tokenTimeout,
        // This timeout fires the same way whether the password was wrong
        // or the BLE link simply dropped / the notification was missed —
        // neither of which specifically means "wrong password", so we
        // report it as what it actually is.
        onTimeout: () => throw Exception(
          'No response from the device. Check the password and that '
          'you stayed in Bluetooth range, then try again.',
        ),
      );

      debugPrint('Received security token');
      securityToken = cleanToken;
      _emit(WifiCredentialsStatus.tokenReceived);

      _emit(WifiCredentialsStatus.sendingAck);
      await writeChar.write(
        utf8.encode('ACK'),
        withoutResponse: !useResponse,
      );

      _emit(WifiCredentialsStatus.waitingForMac);
      final mac = await macCompleter.future.timeout(
        _macTimeout,
        // By this point the device already accepted the WiFi credentials
        // and our ACK, so a timeout here is not a "wrong password" case —
        // it means we lost the BLE link (or missed the notification)
        // after provisioning had already succeeded on the device side.
        onTimeout: () => throw Exception(
          'Connected, but did not receive the device\'s ID before losing '
          'the Bluetooth link. The credentials were likely still applied '
          '— try reconnecting from the home screen.',
        ),
      );

      macAddress = mac;
      debugPrint('Received MAC address: $mac');

      await tokenChar.setNotifyValue(false);
      await notifySub.cancel();
      notifySub = null;

      await device.disconnect();
      _emit(WifiCredentialsStatus.done);
      return mac;
    } catch (e) {
      await notifySub?.cancel();
      _emit(WifiCredentialsStatus.error, e.toString());
      return null;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _statusController.close();
  }
}