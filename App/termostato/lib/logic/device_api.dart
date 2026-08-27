import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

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
  const DeviceApi(this.session);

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

    final uri = Uri.parse('http://${creds.ip}$endpoint');
    final headers = {
      'Authorization': 'Bearer ${creds.token}',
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

      // Fixed: the original called debugPrint(data) where data is a
      // Map/List, which throws at runtime since debugPrint requires a
      // String. This was hit on every successful call.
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
      // Fixed: previously fell back to the default errorCode of 200, which
      // meant a plain network exception looked like neither a success nor
      // a 401 to callers branching on errorCode — it silently fell into
      // whatever the "else" branch was.
      return ApiResult.failure(
        errorMessage: e.toString(),
        failureReason: ApiFailureReason.network,
      );
    }
  }
}