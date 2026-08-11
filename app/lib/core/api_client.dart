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

  Future<List<dynamic>> getMenu() async {
    return await _getRaw({'action': 'menu'}) as List<dynamic>;
  }

  Future<Map<String, dynamic>> createOrder({
    required List<Map<String, dynamic>> items,
    String? memberId,
    String? guestName,
    String? guestPhone,
    required String pickupTime,
    String? voucherCode,
  }) {
    return _post({
      'action': 'createOrder',
      'items': items,
      if (memberId != null) 'memberId': memberId,
      if (guestName != null) 'guestName': guestName,
      if (guestPhone != null) 'guestPhone': guestPhone,
      'pickupTime': pickupTime,
      if (voucherCode != null) 'voucherCode': voucherCode,
    });
  }

  Future<Map<String, dynamic>> getOrderStatus(String orderId) {
    return _get({'action': 'orderStatus', 'orderId': orderId});
  }

  Future<List<dynamic>> getMemberOrders(String memberId) async {
    return await _getRaw({'action': 'memberOrders', 'memberId': memberId})
        as List<dynamic>;
  }

  Future<List<dynamic>> getRewards() async {
    return await _getRaw({'action': 'rewards'}) as List<dynamic>;
  }

  Future<List<dynamic>> getMemberVouchers(String memberId) async {
    return await _getRaw({'action': 'memberVouchers', 'memberId': memberId})
        as List<dynamic>;
  }

  Future<List<dynamic>> getStampHistory(String memberId) async {
    return await _getRaw({'action': 'stampHistory', 'memberId': memberId})
        as List<dynamic>;
  }

  Future<Map<String, dynamic>> redeemReward({
    required String memberId,
    required String rewardId,
  }) {
    return _post({
      'action': 'redeemReward',
      'memberId': memberId,
      'rewardId': rewardId,
    });
  }

  Future<Map<String, dynamic>> createPayment(String orderId) {
    return _post({'action': 'createPayment', 'orderId': orderId});
  }

  Future<Map<String, dynamic>> refundOrder(String orderId) {
    return _post({'action': 'refundOrder', 'orderId': orderId});
  }

  Future<Map<String, dynamic>> _get(Map<String, String> query) async {
    final data = await _getRaw(query);
    return data as Map<String, dynamic>? ?? <String, dynamic>{};
  }

  // Bounded so a slow/unresponsive backend degrades to a visible error
  // instead of leaving screens stuck on a spinner forever — the same
  // failure mode that made Firebase.initializeApp() need a timeout in
  // main.dart (a hung Future never resolves *or* rejects on its own).
  static const _requestTimeout = Duration(seconds: 15);

  Future<dynamic> _getRaw(Map<String, String> query) async {
    final uri = Uri.parse(
      AppConfig.backendBaseUrl,
    ).replace(queryParameters: query);
    final response = await _client.get(uri).timeout(_requestTimeout);
    return _decode(response.body);
  }

  Future<Map<String, dynamic>> _post(Map<String, dynamic> body) async {
    final withKey = {'apiKey': AppConfig.backendApiKey, ...body};
    final response = await _client
        .post(
          Uri.parse(AppConfig.backendBaseUrl),
          // text/plain avoids a failed CORS preflight against the Apps
          // Script Web App on Flutter Web; the backend parses the body as
          // JSON regardless of declared content type. See
          // backend/apps_script/README.md.
          headers: {'Content-Type': 'text/plain;charset=utf-8'},
          body: jsonEncode(withKey),
        )
        .timeout(_requestTimeout);
    final data = _decode(response.body);
    return data as Map<String, dynamic>? ?? <String, dynamic>{};
  }

  dynamic _decode(String body) {
    final dynamic decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      final message = decoded is Map ? decoded['error']?.toString() : null;
      throw ApiException(message ?? 'Unexpected response from server.');
    }
    return decoded['data'];
  }
}
