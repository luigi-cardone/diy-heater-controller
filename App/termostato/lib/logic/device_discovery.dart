import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A device that answered a discovery broadcast.
class DiscoveredDevice {
  final String mac;
  final String ip;

  const DiscoveredDevice({required this.mac, required this.ip});
}

/// Finds the thermostat on the local network via a small UDP broadcast
/// protocol, replacing mDNS (unreliable on Android, especially over
/// hotspots — see DiscoveryService on the firmware side for the matching
/// listener).
///
/// The app broadcasts a short magic string on the local subnet; any
/// device listening replies directly with its MAC and current IP. Since
/// UDP broadcast doesn't require the multicast permission/lock that mDNS
/// does on Android, this is meant to be more robust in practice.
class DeviceDiscovery {
  static const _port = 4210;
  static const _magic = 'DISCOVER_HEATER';

  /// Broadcasts a discovery request and collects every reply received
  /// within [timeout]. Returns all devices that answered — more than one
  /// unit could be on the same network, so callers should match by MAC
  /// rather than assume the first (or only) reply is the right one.
  Future<List<DiscoveredDevice>> discoverAll({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final found = <String, DiscoveredDevice>{}; // keyed by MAC, dedups replies
    RawDatagramSocket? socket;
    StreamSubscription<RawSocketEvent>? sub;

    try {
      socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      socket.broadcastEnabled = true;

      sub = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final packet = socket!.receive();
        if (packet == null) return;

        try {
          final message = utf8.decode(packet.data);
          final json = jsonDecode(message) as Map<String, dynamic>;
          final mac = json['mac'] as String?;
          final ip = json['ip'] as String?;
          if (mac != null && ip != null) {
            found[mac.toLowerCase()] =
                DiscoveredDevice(mac: mac.toLowerCase(), ip: ip);
          }
        } catch (_) {
          // Not our reply format (or malformed) — the broadcast channel
          // is shared with whatever else is on the network, so just
          // ignore anything that doesn't parse.
        }
      });

      socket.send(
        utf8.encode(_magic),
        InternetAddress('255.255.255.255'),
        _port,
      );

      await Future<void>.delayed(timeout);
    } finally {
      await sub?.cancel();
      socket?.close();
    }

    return found.values.toList();
  }

  /// Convenience wrapper around [discoverAll] that returns only the
  /// device whose MAC matches [mac] (case-insensitive), or null if it
  /// didn't answer within [timeout].
  Future<DiscoveredDevice?> discoverByMac(
    String mac, {
    Duration timeout = const Duration(seconds: 2),
  }) async {
    final target = mac.toLowerCase();
    final all = await discoverAll(timeout: timeout);
    for (final device in all) {
      if (device.mac == target) return device;
    }
    return null;
  }
}