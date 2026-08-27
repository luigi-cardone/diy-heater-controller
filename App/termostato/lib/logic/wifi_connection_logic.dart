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
  done,
  error,
}

/// Handles Wi-Fi network scanning and sending Wi-Fi credentials to the
/// thermostat over BLE, then waits for the device's security token.
class WifiCredentialsLogic {
  static const writeCharacteristicUuid =
      "a1043a80-4c0b-4b92-a9ac-dbd249a00d40";
  static const tokenCharacteristicUuid =
      "f33d62f3-a657-41b4-acd1-31e1e1496b74";

  static const _serviceDiscoveryTimeout = Duration(seconds: 10);
  static const _tokenTimeout = Duration(seconds: 15);

  String? securityToken;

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
  /// notification, sends an ACK, then disconnects.
  ///
  /// Returns the cleaned token string, or null (with [lastError] set) on
  /// failure.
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

    StreamSubscription<List<int>>? tokenSub;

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

      // Subscribe BEFORE writing, so a fast response can't be missed.
      _emit(WifiCredentialsStatus.waitingForToken);
      await tokenChar.setNotifyValue(true);

      final tokenCompleter = Completer<String>();
      tokenSub = tokenChar.lastValueStream.listen((value) {
        if (value.isNotEmpty && !tokenCompleter.isCompleted) {
          tokenCompleter.complete(utf8.decode(value));
        }
      });

      final payload = utf8.encode('$ssid;$password');
      final useResponse = writeChar.properties.write;
      await writeChar.write(payload, withoutResponse: !useResponse);

      final rawToken = await tokenCompleter.future.timeout(
        _tokenTimeout,
        // Fixed: this used to unconditionally throw "Wrong password", but
        // the exact same timeout fires if the BLE link drops or the
        // notification is simply missed — neither of which means the
        // password was wrong. Report it as what it actually is.
        onTimeout: () => throw Exception(
          'No response from the device. Check the password and that '
          'you stayed in Bluetooth range, then try again.',
        ),
      );

      await tokenChar.setNotifyValue(false);
      await tokenSub.cancel();
      tokenSub = null;

      final cleanToken = rawToken.replaceFirst("TOKEN:", "");
      debugPrint('Received security token');
      securityToken = cleanToken;
      _emit(WifiCredentialsStatus.tokenReceived);

      _emit(WifiCredentialsStatus.sendingAck);
      await writeChar.write(
        utf8.encode('ACK'),
        withoutResponse: !useResponse,
      );

      await device.disconnect();
      _emit(WifiCredentialsStatus.done);
      return cleanToken;
    } catch (e) {
      await tokenSub?.cancel();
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