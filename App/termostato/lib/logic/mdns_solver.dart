// lib/logic/mdns_resolver.dart
import 'dart:async';
import 'package:multicast_dns/multicast_dns.dart';

/// Resolves a ".local" mDNS hostname to an IPv4 address on the local
/// network. Returns null if nothing responds within [timeout].
Future<String?> resolveMdnsHost(
  String hostname, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final client = MDnsClient();
  try {
    await client.start();
    final stream = client
        .lookup<IPAddressResourceRecord>(
          ResourceRecordQuery.addressIPv4(hostname),
        )
        .timeout(timeout, onTimeout: (sink) => sink.close());

    await for (final record in stream) {
      return record.address.address;
    }
  } catch (_) {
    // swallow — treated as "not found" below
  } finally {
    client.stop();
  }
  return null;
}