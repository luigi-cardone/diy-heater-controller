import 'package:flutter/foundation.dart';
import 'package:flutter_session_manager/flutter_session_manager.dart';
import 'dart:convert';

/// Immutable snapshot of what's needed to talk to the thermostat.
class DeviceCredentials {
  final String ip;
  final String token;

  /// The device's WiFi MAC address, received over BLE right after pairing.
  /// Stable across DHCP lease renewals — used to re-discover the device
  /// via [DeviceDiscovery] if [ip] ever stops responding.
  final String mac;

  const DeviceCredentials({
    required this.ip,
    required this.token,
    required this.mac,
  });

  DeviceCredentials copyWith({String? ip, String? token, String? mac}) =>
      DeviceCredentials(
        ip: ip ?? this.ip,
        token: token ?? this.token,
        mac: mac ?? this.mac,
      );

  Map<String, dynamic> toJson() => {'ip': ip, 'token': token, 'mac': mac};

  factory DeviceCredentials.fromJson(Map<String, dynamic> json) =>
      DeviceCredentials(
        ip: json['ip'] as String,
        token: json['token'] as String,
        // Falls back to '' for sessions saved before this field existed,
        // rather than crashing on load — those sessions just won't be
        // eligible for auto-rediscovery until the user re-pairs.
        mac: json['mac'] as String? ?? '',
      );
}

/// Single source of truth for "are we authenticated with a device, and with
/// what credentials". This replaces the old `DeviceSession` factory, which
/// mutated static fields from what looked like an object constructor and
/// could be read before `load()` had ever populated it.
///
/// One instance is created in `main()` and threaded down to the screens
/// that need it, instead of screens reaching for statics directly. That
/// makes the dependency explicit and testable (you can hand a screen a
/// fake `SessionController` in a widget test).
class SessionController extends ChangeNotifier {
  static const _storageKey = '_session';

  DeviceCredentials? _credentials;
  bool _loaded = false;

  DeviceCredentials? get credentials => _credentials;
  bool get isReady => _credentials != null;

  /// True once [load] has completed (successfully or not). Screens that
  /// make routing decisions based on session state should await [load]
  /// rather than read stale in-memory state.
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      final stored = await SessionManager().get(_storageKey);

      debugPrint("Stored session: $stored");
      debugPrint("Stored type: ${stored.runtimeType}");

      if (stored is Map) {
        _credentials = DeviceCredentials.fromJson(
          Map<String, dynamic>.from(stored),
        );
      }
    } catch (e) {
      debugPrint("Session load error: $e");
      _credentials = null;
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> save(DeviceCredentials credentials) async {
    _credentials = credentials;
    notifyListeners();

    try {
      await SessionManager().set(
        _storageKey,
        jsonEncode(credentials.toJson()),
      );

      debugPrint("Session saved: ${credentials.toJson()}");
    } catch (e) {
      debugPrint("Session save failed: $e");
    }
  }

  /// Used after the security-PIN screen replaces the provisioning token
  /// with the user's chosen PIN.
  Future<void> updateToken(String token) async {
    final current = _credentials;
    if (current == null) return;
    await save(current.copyWith(token: token));
  }

  /// Used by [DeviceApi] when re-discovery finds the device at a new IP
  /// (e.g. after a DHCP lease change), so the corrected IP is persisted
  /// instead of being re-discovered on every single request.
  Future<void> updateIp(String ip) async {
    final current = _credentials;
    if (current == null) return;
    await save(current.copyWith(ip: ip));
  }

  Future<void> clear() async {
    _credentials = null;
    notifyListeners();
    try {
      await SessionManager().remove(_storageKey);
    } catch (_) {}
  }
}