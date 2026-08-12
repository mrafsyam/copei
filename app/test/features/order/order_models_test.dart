import 'package:copei_coffee/features/order/order_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderSummary.fromJson', () {
    test('parses a known status', () {
      final order = OrderSummary.fromJson(const {
        'orderId': 'CP1',
        'orderStatus': 'Preparing',
        'paymentStatus': 'Paid',
        'pickupTime': 'ASAP',
        'total': 15.5,
        'items': [],
      });
      expect(order.status, OrderStatus.preparing);
      expect(order.paymentStatus, 'Paid');
      expect(order.total, 15.5);
    });

    test('falls back to unknown for an unrecognized status', () {
      final order = OrderSummary.fromJson(const {
        'orderId': 'CP1',
        'orderStatus': 'SomethingElse',
        'items': [],
      });
      expect(order.status, OrderStatus.unknown);
    });

    test('defaults paymentStatus and pickupTime when missing', () {
      final order = OrderSummary.fromJson(const {'orderId': 'CP1', 'items': []});
      expect(order.paymentStatus, 'Pending');
      expect(order.pickupTime, 'ASAP');
      expect(order.total, 0);
    });

    test('parses nested order line items', () {
      final order = OrderSummary.fromJson(const {
        'orderId': 'CP1',
        'items': [
          {
            'itemId': 'i1',
            'name': 'Latte',
            'variant': 'iced',
            'quantity': 2,
            'lineTotal': 20,
            'addOns': [
              {'name': 'Syrup', 'price': 2},
            ],
          },
        ],
      });
      expect(order.items, hasLength(1));
      final line = order.items.single;
      expect(line.name, 'Latte');
      expect(line.quantity, 2);
      expect(line.addOns.single.name, 'Syrup');
    });
  });

  group('OrderLineSummary.unitPrice', () {
    test('backs out per-unit price from lineTotal minus add-ons', () {
      final line = OrderLineSummary.fromJson(const {
        'itemId': 'i1',
        'quantity': 2,
        'lineTotal': 26, // (unitPrice + addOnTotal) * quantity = 26
        'addOns': [
          {'name': 'Extra Shot', 'price': 3},
        ],
      });
      // lineTotal / quantity = 13 per unit including add-ons; minus addOnTotal (3) = 10
      expect(line.unitPrice, 10);
    });

    test('returns 0 when quantity is 0 (avoids division by zero)', () {
      final line = OrderLineSummary.fromJson(const {
        'itemId': 'i1',
        'quantity': 0,
        'lineTotal': 0,
        'addOns': [],
      });
      expect(line.unitPrice, 0);
    });
  });
}
