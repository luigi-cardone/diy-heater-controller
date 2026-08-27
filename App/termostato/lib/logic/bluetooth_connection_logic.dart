import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum BleConnectStatus {
  requestingPermissions,
  permissionsDenied,
  permissionsPermanentlyDenied,
  bluetoothUnsupported,
  waitingForBluetoothOn,
  scanning,
  connecting,
  connected,
  error,
}

class BluetoothConnectionLogic {
  static const serviceUuid = "aa5cf4ff-5be5-4527-9b5a-b524b10df1a8";
  static const _maxPermissionAttempts = 2;

  static BluetoothDevice? connectedDevice;

  final _statusController = StreamController<BleConnectStatus>.broadcast();
  Stream<BleConnectStatus> get statusStream => _statusController.stream;

  StreamSubscription<List<ScanResult>>? _scanSub;
  bool _cancelled = false;

  void _emit(BleConnectStatus status) {
    if (!_statusController.isClosed) _statusController.add(status);
  }

  static bool isConnected(){
    return connectedDevice != null;
  }

  Future<bool> _needsLegacyLocationPermission() async {
    if (!Platform.isAndroid) return false;
    final info = await DeviceInfoPlugin().androidInfo;
    return info.version.sdkInt < 31;
  }

  /// Requests permissions, retrying denied (but not permanently denied)
  /// permissions up to [_maxPermissionAttempts] times.
  Future<bool> requestPermissions() async {
    _emit(BleConnectStatus.requestingPermissions);

    final needsLocation = await _needsLegacyLocationPermission();
    final permissions = <Permission>[
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      if (needsLocation) Permission.locationWhenInUse,
    ];

    for (var attempt = 0; attempt < _maxPermissionAttempts; attempt++) {
      final statuses = await permissions.request();

      final permanentlyDenied =
          statuses.values.any((s) => s.isPermanentlyDenied);
      if (permanentlyDenied) {
        _emit(BleConnectStatus.permissionsPermanentlyDenied);
        return false;
      }

      final allGranted = statuses.values.every((s) => s.isGranted);
      if (allGranted) return true;

      // Only retry the ones that were denied (not permanently).
      permissions
        ..clear()
        ..addAll(statuses.entries
            .where((e) => e.value.isDenied)
            .map((e) => e.key));
    }

    _emit(BleConnectStatus.permissionsDenied);
    return false;
  }

  /// Opens the app settings screen so the user can grant a permanently
  /// denied permission manually.
  Future<void> openSettings() => openAppSettings();

  Future<bool> ensureBluetoothEnabled() async {
    if (!await FlutterBluePlus.isSupported) {
      _emit(BleConnectStatus.bluetoothUnsupported);
      return false;
    }

    if (FlutterBluePlus.adapterStateNow == BluetoothAdapterState.on) {
      return true;
    }

    _emit(BleConnectStatus.waitingForBluetoothOn);

    if (Platform.isAndroid) {
      try {
        await FlutterBluePlus.turnOn();
      } catch (_) {
        // User may have dismissed the system prompt; fall through and
        // wait on adapterState below in case they enable it manually.
      }
    }

    final state = await FlutterBluePlus.adapterState
        .firstWhere((s) =>
            s == BluetoothAdapterState.on ||
            s == BluetoothAdapterState.off)
        .timeout(const Duration(seconds: 15),
            onTimeout: () => FlutterBluePlus.adapterStateNow);

    return state == BluetoothAdapterState.on;
  }

  /// Scans indefinitely (in bounded chunks) until a device advertising
  /// [serviceUuid] is found, or [stopScanning] is called.
  Future<BluetoothDevice?> connect({
    Duration scanWindow = const Duration(seconds: 10),
  }) async {
    _cancelled = false;
    _emit(BleConnectStatus.scanning);

    // Reuse an already-connected device if the OS knows about one.
    final alreadyConnected = FlutterBluePlus.connectedDevices;
    for (final device in alreadyConnected) {
      final services = await device.discoverServices();
      if (services.any(
          (s) => s.uuid.toString().toLowerCase() == serviceUuid.toLowerCase())) {
        connectedDevice = device;
        _emit(BleConnectStatus.connected);
        return device;
      }
    }

    while (!_cancelled) {
      final completer = Completer<BluetoothDevice?>();

      await _scanSub?.cancel();
      _scanSub = FlutterBluePlus.onScanResults.listen((results) {
        if (results.isNotEmpty && !completer.isCompleted) {
          completer.complete(results.first.device);
        }
      }, onError: (e) {
        if (!completer.isCompleted) completer.completeError(e);
      });

      try {
        await FlutterBluePlus.startScan(
          withServices: [Guid(serviceUuid)],
          timeout: scanWindow,
        );
      } catch (e) {
        _emit(BleConnectStatus.error);
        await _scanSub?.cancel();
        return null;
      }

      final found = await completer.future
          .timeout(scanWindow, onTimeout: () => null);

      await FlutterBluePlus.stopScan();
      await _scanSub?.cancel();

      if (found != null) {
        _emit(BleConnectStatus.connecting);
        try {
          await found.connect();
          connectedDevice = found;
          _emit(BleConnectStatus.connected);
          return found;
        } catch (e) {
          _emit(BleConnectStatus.error);
          // Loop again in case it was a transient failure.
        }
      }
      // else: nothing found this window — loop and scan again.
    }

    return null;
  }

  void stopScanning() {
    _cancelled = true;
    FlutterBluePlus.stopScan();
    _scanSub?.cancel();
  }

  Future<void> disconnect() async {
    await connectedDevice?.disconnect();
    connectedDevice = null;
  }

  void dispose() {
    stopScanning();
    _statusController.close();
  }
}