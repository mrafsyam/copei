import 'dart:convert';

import 'order_log_stub.dart'
    if (dart.library.js_interop) 'order_log_web.dart'
    as impl;
import 'pending_order.dart';

/// URL of the Google Apps Script web app that adds each order to the
/// "Copei Coffee Orders" Google Sheet. Set at build time with
/// `--dart-define=ORDER_LOG_URL=...` (the Pages workflow reads it from the
/// ORDER_LOG_URL repository variable). Empty means logging is off.
const orderLogUrl = String.fromEnvironment('ORDER_LOG_URL');

/// The JSON sent to the order log for [order].
Map<String, dynamic> orderLogPayload(PendingOrder order) => {
  'placedAt': order.placedAt.toUtc().toIso8601String(),
  'name': order.name,
  'phone': order.phone,
  'pickup': order.pickup,
  'total': order.total,
  'lines': [for (final l in order.lines) l.toJson()],
};

/// Sends [order] to the Google Sheet log, fire-and-forget. Never throws and
/// never waits on the network, so it can't block or break the WhatsApp
/// redirect. Returns whether the request was handed off.
bool logOrderToSheet(PendingOrder order, {String url = orderLogUrl}) {
  if (url.isEmpty) return false;
  try {
    return impl.sendOrderLog(url, jsonEncode(orderLogPayload(order)));
  } catch (_) {
    return false;
  }
}
