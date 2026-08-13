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

  Future<List<dynamic>> getNotifications(String memberId) async {
    return await _getRaw({'action': 'notifications', 'memberId': memberId})
        as List<dynamic>;
  }

  Future<Map<String, dynamic>> registerDeviceToken({
    required String memberId,
    required String fcmToken,
  }) {
    return _post({
      'action': 'registerDeviceToken',
      'memberId': memberId,
      'fcmToken': fcmToken,
    });
  }

  // ===================== Admin (Phase 7) =====================
  //
  // Every method below sends `staffEmail` alongside the usual `apiKey`,
  // matching the backend's `requireStaff_`/`requireStaffFromParams_` gate
  // (see backend/apps_script/README.md's "Admin authorization" section).
  // `staffLookup` is the one exception — it's the bootstrapping check
  // that determines *whether* the caller is staff, so it only needs
  // `apiKey`.

  Future<Map<String, dynamic>> staffLookup(String email) {
    return _get({'action': 'staffLookup', 'email': email});
  }

  Future<List<dynamic>> getAllOrders(String staffEmail) async {
    return await _getRaw({
          'action': 'adminOrders',
          'staffEmail': staffEmail,
        })
        as List<dynamic>;
  }

  Future<List<dynamic>> getAllMenuItems(String staffEmail) async {
    return await _getRaw({'action': 'adminMenu', 'staffEmail': staffEmail})
        as List<dynamic>;
  }

  Future<Map<String, dynamic>> getReport(String staffEmail) {
    return _get({'action': 'adminReport', 'staffEmail': staffEmail});
  }

  Future<List<dynamic>> getAllLoyaltyConfig(String staffEmail) async {
    return await _getRaw({
          'action': 'adminLoyaltyConfig',
          'staffEmail': staffEmail,
        })
        as List<dynamic>;
  }

  Future<List<dynamic>> getAllRewards(String staffEmail) async {
    return await _getRaw({'action': 'adminRewards', 'staffEmail': staffEmail})
        as List<dynamic>;
  }

  Future<Map<String, dynamic>> updateOrderStatus({
    required String staffEmail,
    required String orderId,
    required String orderStatus,
  }) {
    return _post({
      'action': 'updateOrderStatus',
      'staffEmail': staffEmail,
      'orderId': orderId,
      'orderStatus': orderStatus,
    });
  }

  Future<Map<String, dynamic>> upsertMenuItem({
    required String staffEmail,
    String? itemId,
    required String category,
    required String name,
    String? description,
    double? priceIced,
    double? priceHot,
    String? badge,
    bool available = true,
    int sortOrder = 0,
  }) {
    return _post({
      'action': 'upsertMenuItem',
      'staffEmail': staffEmail,
      if (itemId != null) 'itemId': itemId,
      'category': category,
      'name': name,
      if (description != null) 'description': description,
      if (priceIced != null) 'priceIced': priceIced,
      if (priceHot != null) 'priceHot': priceHot,
      if (badge != null) 'badge': badge,
      'available': available,
      'sortOrder': sortOrder,
    });
  }

  Future<Map<String, dynamic>> issuePromoVoucher({
    required String staffEmail,
    required String memberId,
    String? type,
    String? eligibleItems,
    int? validityDays,
  }) {
    return _post({
      'action': 'issuePromoVoucher',
      'staffEmail': staffEmail,
      'memberId': memberId,
      if (type != null) 'type': type,
      if (eligibleItems != null) 'eligibleItems': eligibleItems,
      if (validityDays != null) 'validityDays': validityDays,
    });
  }

  Future<Map<String, dynamic>> updateLoyaltyConfig({
    required String staffEmail,
    required String key,
    required String value,
    String? description,
  }) {
    return _post({
      'action': 'updateLoyaltyConfig',
      'staffEmail': staffEmail,
      'key': key,
      'value': value,
      if (description != null) 'description': description,
    });
  }

  Future<Map<String, dynamic>> upsertReward({
    required String staffEmail,
    String? rewardId,
    required String name,
    required int stampCost,
    String? eligibleItems,
    int validityDays = 30,
    bool active = true,
  }) {
    return _post({
      'action': 'upsertReward',
      'staffEmail': staffEmail,
      if (rewardId != null) 'rewardId': rewardId,
      'name': name,
      'stampCost': stampCost,
      if (eligibleItems != null) 'eligibleItems': eligibleItems,
      'validityDays': validityDays,
      'active': active,
    });
  }

  Future<Map<String, dynamic>> createNotification({
    required String staffEmail,
    required String title,
    required String body,
    String? type,
    String? memberId,
  }) {
    return _post({
      'action': 'createNotification',
      'staffEmail': staffEmail,
      'title': title,
      'body': body,
      if (type != null) 'type': type,
      if (memberId != null) 'memberId': memberId,
    });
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
    // Every GET carries apiKey, mirroring `_post` — most read actions
    // ignore it (see backend/apps_script/README.md), but the ones that
    // return a specific member's or staff member's data
    // (member/memberOrders/memberVouchers/stampHistory/notifications,
    // staffLookup, adminOrders, ...) require it server-side via
    // requireApiKeyFromParams_/requireStaffFromParams_ in Code.gs.
    final uri = Uri.parse(AppConfig.backendBaseUrl).replace(
      queryParameters: {'apiKey': AppConfig.backendApiKey, ...query},
    );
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
