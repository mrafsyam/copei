import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_config.dart';

/// Thrown when the backend responds with `{ "ok": false, "error": ... }`,
/// or with a shape the client doesn't recognize.
class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Talks to the Copei Coffee Apps Script backend (see
/// backend/apps_script/README.md for the endpoint reference).
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<Map<String, dynamic>> registerMember({
    required String memberId,
    required String name,
    String? email,
    String? phone,
    DateTime? dob,
    String? preferredOutletId,
  }) {
    return _post({
      'action': 'registerMember',
      'memberId': memberId,
      'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (dob != null) 'dob': dob.toIso8601String(),
      if (preferredOutletId != null) 'preferredOutletId': preferredOutletId,
    });
  }

  Future<Map<String, dynamic>> getMember(String memberId) {
    return _get({'action': 'member', 'memberId': memberId});
  }

  Future<Map<String, dynamic>> updateMember({
    required String memberId,
    String? name,
    String? email,
    String? phone,
    DateTime? dob,
    String? preferredOutletId,
  }) {
    return _post({
      'action': 'updateMember',
      'memberId': memberId,
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (dob != null) 'dob': dob.toIso8601String(),
      if (preferredOutletId != null) 'preferredOutletId': preferredOutletId,
    });
  }

  /// Backfills stamps for a guest order placed within the last hour, once
  /// the guest has just signed up. See requirements.md's guest→member
  /// conversion policy.
  Future<Map<String, dynamic>> convertGuestOrders({
    required String memberId,
    required String guestPhone,
  }) {
    return _post({
      'action': 'convertGuestOrders',
      'memberId': memberId,
      'guestPhone': guestPhone,
    });
  }

  Future<Map<String, dynamic>> _get(Map<String, String> query) async {
    final uri = Uri.parse(
      AppConfig.backendBaseUrl,
    ).replace(queryParameters: query);
    final response = await _client.get(uri);
    return _decode(response.body);
  }

  Future<Map<String, dynamic>> _post(Map<String, dynamic> body) async {
    final withKey = {'apiKey': AppConfig.backendApiKey, ...body};
    final response = await _client.post(
      Uri.parse(AppConfig.backendBaseUrl),
      // text/plain avoids a failed CORS preflight against the Apps Script
      // Web App on Flutter Web; the backend parses the body as JSON
      // regardless of declared content type. See
      // backend/apps_script/README.md.
      headers: {'Content-Type': 'text/plain;charset=utf-8'},
      body: jsonEncode(withKey),
    );
    return _decode(response.body);
  }

  Map<String, dynamic> _decode(String body) {
    final dynamic decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      final message = decoded is Map ? decoded['error']?.toString() : null;
      throw ApiException(message ?? 'Unexpected response from server.');
    }
    return decoded['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
  }
}
