import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/currency.dart';
import '../../core/outlet_info.dart';
import '../cart/cart_models.dart';

/// One line of a placed order, frozen at checkout so the Pay screen and the
/// WhatsApp message don't change if the menu does.
class OrderLine {
  const OrderLine({
    required this.title,
    required this.addOnLabel,
    required this.quantity,
    required this.lineTotal,
  });

  factory OrderLine.fromCartLine(CartLine line) => OrderLine(
    title: line.title,
    addOnLabel: line.addOnLabel,
    quantity: line.quantity,
    lineTotal: line.lineTotal,
  );

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    title: json['title'] as String,
    addOnLabel: json['addOnLabel'] as String?,
    quantity: json['quantity'] as int,
    lineTotal: (json['lineTotal'] as num).toDouble(),
  );

  final String title; // "Latte (Iced, Hazelnut)"
  final String? addOnLabel; // "+ Extra Shot"
  final int quantity;
  final double lineTotal;

  Map<String, dynamic> toJson() => {
    'title': title,
    'addOnLabel': addOnLabel,
    'quantity': quantity,
    'lineTotal': lineTotal,
  };

  /// "2x Latte (Iced, Hazelnut) + Extra Shot - RM 28.00"
  String get summary {
    final addOns = addOnLabel == null ? '' : ' $addOnLabel';
    return '${quantity}x $title$addOns - ${formatMyr(lineTotal)}';
  }
}

/// An order the customer has placed but may not have sent or paid yet.
/// There is no backend: this lives only on the customer's phone, so the
/// Pay screen survives the browser reloading while they're in their
/// banking app. The order only reaches Copei when they send it on WhatsApp.
class PendingOrder {
  const PendingOrder({
    required this.lines,
    required this.name,
    required this.phone,
    required this.pickup,
    required this.placedAt,
    this.cartLines = const [],
    this.loggedToSheet = false,
    this.paidAt,
    this.whatsAppOpened = false,
    this.sentAt,
  });

  factory PendingOrder.fromJson(Map<String, dynamic> json) => PendingOrder(
    lines: (json['lines'] as List)
        .map((e) => OrderLine.fromJson(e as Map<String, dynamic>))
        .toList(),
    name: json['name'] as String,
    phone: json['phone'] as String,
    pickup: json['pickup'] as String,
    placedAt: DateTime.parse(json['placedAt'] as String),
    cartLines: [
      for (final l in json['cartLines'] as List? ?? const [])
        CartLine.fromJson(l as Map<String, dynamic>),
    ],
    loggedToSheet: json['loggedToSheet'] as bool? ?? false,
    paidAt: _parseDate(json['paidAt']),
    whatsAppOpened: json['whatsAppOpened'] as bool? ?? false,
    sentAt: _parseDate(json['sentAt']),
  );

  static DateTime? _parseDate(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  final List<OrderLine> lines;
  final String name;
  final String phone;

  /// "ASAP" or a time such as "9:30 PM".
  final String pickup;
  final DateTime placedAt;

  /// The cart as it was at checkout, so Edit order on the Pay screen can
  /// put it back, even after the browser reloaded and lost the cart.
  final List<CartLine> cartLines;

  /// Whether this order has already been sent to the Google Sheet log, so
  /// tapping "Send order on WhatsApp" again doesn't add a second row.
  final bool loggedToSheet;

  /// When the customer said they'd paid (step 1 on the Pay screen). The
  /// app can't see the bank transfer, so this is their word for it.
  final DateTime? paidAt;

  /// Whether the customer has opened WhatsApp with the order (step 2).
  /// Opening isn't sending, so the Pay screen then asks whether they
  /// pressed Send.
  final bool whatsAppOpened;

  /// When the customer confirmed they pressed Send in WhatsApp.
  final DateTime? sentAt;

  bool get isPaid => paidAt != null;
  bool get isSent => sentAt != null;

  PendingOrder copyWith({
    bool? loggedToSheet,
    DateTime? paidAt,
    bool clearPaid = false,
    bool? whatsAppOpened,
    DateTime? sentAt,
  }) => PendingOrder(
    lines: lines,
    name: name,
    phone: phone,
    pickup: pickup,
    placedAt: placedAt,
    cartLines: cartLines,
    loggedToSheet: loggedToSheet ?? this.loggedToSheet,
    paidAt: clearPaid ? null : (paidAt ?? this.paidAt),
    whatsAppOpened: whatsAppOpened ?? this.whatsAppOpened,
    sentAt: sentAt ?? this.sentAt,
  );

  double get total => lines.fold(0, (sum, l) => sum + l.lineTotal);

  Map<String, dynamic> toJson() => {
    'lines': lines.map((l) => l.toJson()).toList(),
    'name': name,
    'phone': phone,
    'pickup': pickup,
    'placedAt': placedAt.toIso8601String(),
    'cartLines': [for (final l in cartLines) l.toJson()],
    'loggedToSheet': loggedToSheet,
    'paidAt': paidAt?.toIso8601String(),
    'whatsAppOpened': whatsAppOpened,
    'sentAt': sentAt?.toIso8601String(),
  };

  /// The text pre-filled in WhatsApp. Kept in English whatever the app's
  /// language, so the owner always gets the same format.
  String get whatsAppMessage {
    final buffer = StringBuffer()
      ..writeln('Hi Copei! New order:')
      ..writeln();
    for (final line in lines) {
      buffer.writeln(line.summary);
    }
    buffer
      ..writeln()
      ..writeln('Total: ${formatMyr(total)}')
      ..writeln('Name: $name')
      ..writeln('Phone: $phone')
      ..writeln('Pickup: $pickup')
      ..writeln()
      ..write('Paid by DuitNow QR. Receipt attached.');
    return buffer.toString();
  }

  /// The wa.me link that opens Copei's chat with [whatsAppMessage] typed in.
  Uri get whatsAppUri => Uri.https('wa.me', '/${OutletInfo.whatsAppNumber}', {
    'text': whatsAppMessage,
  });
}

const _pendingOrderKey = 'pending_order';

/// How long a placed order stays on the phone. Long enough to cover paying
/// and coming back; short enough that yesterday's order doesn't reappear.
const pendingOrderLifetime = Duration(hours: 12);

class PendingOrderController extends AsyncNotifier<PendingOrder?> {
  @override
  Future<PendingOrder?> build() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingOrderKey);
    if (raw == null) return null;
    try {
      final order = PendingOrder.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (DateTime.now().difference(order.placedAt) > pendingOrderLifetime) {
        await prefs.remove(_pendingOrderKey);
        return null;
      }
      return order;
    } catch (_) {
      // Saved by an older version, or corrupted: drop it.
      await prefs.remove(_pendingOrderKey);
      return null;
    }
  }

  Future<void> save(PendingOrder order) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingOrderKey, jsonEncode(order.toJson()));
    state = AsyncData(order);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pendingOrderKey);
    state = const AsyncData(null);
  }
}

final pendingOrderProvider =
    AsyncNotifierProvider<PendingOrderController, PendingOrder?>(PendingOrderController.new);
