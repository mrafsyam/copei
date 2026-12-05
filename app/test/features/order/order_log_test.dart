import 'dart:convert';

import 'package:copei_coffee/features/order/order_log.dart';
import 'package:copei_coffee/features/order/pending_order.dart';
import 'package:flutter_test/flutter_test.dart';

PendingOrder _order({bool logged = false}) => PendingOrder(
  lines: const [
    OrderLine(
      title: 'Latte (Iced, Hazelnut)',
      addOnLabel: '+ Extra Shot',
      quantity: 2,
      lineTotal: 28,
    ),
    OrderLine(
      title: 'Iced Peach Tea (Iced)',
      addOnLabel: null,
      quantity: 1,
      lineTotal: 7,
    ),
  ],
  name: 'Ali',
  phone: '012-3456789',
  pickup: '9:30 PM',
  placedAt: DateTime.utc(2026, 12, 5, 13, 30),
  loggedToSheet: logged,
);

void main() {
  test('payload carries what the sheet needs, with time in UTC', () {
    final payload = orderLogPayload(_order());
    expect(payload['placedAt'], '2026-12-05T13:30:00.000Z');
    expect(payload['name'], 'Ali');
    expect(payload['phone'], '012-3456789');
    expect(payload['pickup'], '9:30 PM');
    expect(payload['total'], 35);
    expect((payload['lines'] as List).length, 2);
    expect(() => jsonEncode(payload), returnsNormally);
  });

  test('logging is off when no URL is configured', () {
    expect(orderLogUrl, isEmpty);
    expect(logOrderToSheet(_order()), isFalse);
  });

  test('loggedToSheet survives saving and loading', () {
    final order = _order().copyWith(loggedToSheet: true);
    final restored = PendingOrder.fromJson(
      jsonDecode(jsonEncode(order.toJson())) as Map<String, dynamic>,
    );
    expect(restored.loggedToSheet, isTrue);
    expect(restored.total, 35);
  });

  test('orders saved before this change load as not logged', () {
    final json = _order().toJson()..remove('loggedToSheet');
    expect(PendingOrder.fromJson(json).loggedToSheet, isFalse);
  });
}
