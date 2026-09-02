import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'device_discovery.dart';
import 'device_session.dart';

enum ApiFailureReason {
  /// No session/credentials at all — never even tried the request.
  noSession,

  /// Request never got a response (device offline, DNS, timeout, etc).
  network,

  /// Device responded 401 — token is rejected, needs re-provisioning.
  unauthorized,

  /// Device responded with some other non-2xx status.
  deviceError,
}

class ApiResult {
  final bool success;
  final dynamic data;
  final String? errorMessage;

  /// Null when the request never reached the device (see [failureReason]).
  final int? statusCode;
  final ApiFailureReason? failureReason;

  const ApiResult.ok(this.data)
      : success = true,
        errorMessage = null,
        statusCode = 200,
        failureReason = null;

  const ApiResult.failure({
    required this.errorMessage,
    required this.failureReason,
    this.data,
    this.statusCode,
  }) : success = false;

  bool get isUnauthorized => failureReason == ApiFailureReason.unauthorized;
}

/// Talks to the thermostat over the local network.
///
/// Takes a [SessionController] instead of reading static fields directly,
/// so callers can't accidentally hit the device before a session exists
/// and so this class is easy to unit test with a fake controller.
class DeviceApi {
  final SessionController session;
  final DeviceDiscovery _discovery;

  DeviceApi(this.session, {DeviceDiscovery? discovery})
      : _discovery = discovery ?? DeviceDiscovery();

  Future<ApiResult> get(String endpoint) => _request('GET', endpoint);

  Future<ApiResult> post(String endpoint, Map<String, dynamic> body) =>
      _request('POST', endpoint, body);

  Future<ApiResult> _request(
    String method,
    String endpoint, [
    Map<String, dynamic>? body,
  ]) async {
    final creds = session.credentials;
    if (creds == null) {
      return const ApiResult.failure(
        errorMessage: 'Device not connected',
        failureReason: ApiFailureReason.noSession,
      );
    }

    final result = await _send(method, creds.ip, creds.token, endpoint, body);

    // Only worth retrying a genuine network failure (device unreachable
    // at this IP) — a 401 or a device-side error means we *did* reach
    // something, just not successfully, so re-discovering won't help.
    if (result.failureReason != ApiFailureReason.network) {
      return result;
    }

    if (creds.mac.isEmpty) {
      // Nothing to re-discover with — session predates the MAC field, or
      // pairing never captured one. Surface the original failure as-is.
      return result;
    }

    final found = await _discovery.discoverByMac(creds.mac);
    if (found == null || found.ip == creds.ip) {
      // Either nothing answered, or it answered with the same IP we
      // already tried — the device is genuinely unreachable right now,
      // not just stale-IP'd.
      return result;
    }

    debugPrint(
      'DeviceApi: rediscovered ${creds.mac} at ${found.ip} '
      '(was ${creds.ip}), retrying',
    );

    await session.updateIp(found.ip);
    return _send(method, found.ip, creds.token, endpoint, body);
  }

  Future<ApiResult> _send(
    String method,
    String ip,
    String token,
    String endpoint,
    Map<String, dynamic>? body,
  ) async {
    final uri = Uri.parse('http://$ip$endpoint');
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    try {
      final response = method == 'GET'
          ? await http.get(uri, headers: headers)
          : await http.post(uri, headers: headers, body: jsonEncode(body));

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null; // device returned a non-JSON body; don't crash on it
      }

      debugPrint('DeviceApi $method $endpoint -> ${response.statusCode}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return ApiResult.ok(data);
      }

      return ApiResult.failure(
        data: data,
        statusCode: response.statusCode,
        errorMessage: (data is Map ? data['error'] as String? : null) ??
            'Request failed (${response.statusCode})',
        failureReason: response.statusCode == 401
            ? ApiFailureReason.unauthorized
            : ApiFailureReason.deviceError,
      );
    } catch (e) {
      return ApiResult.failure(
        errorMessage: e.toString(),
        failureReason: ApiFailureReason.network,
      );
    }
  }
}