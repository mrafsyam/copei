import 'package:copei_coffee/features/cart/cart_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CartAddOn', () {
    test('fromJson/toJson round-trip', () {
      const addOn = CartAddOn(name: 'Extra Shot', price: 3);
      final json = addOn.toJson();
      final parsed = CartAddOn.fromJson(json);
      expect(parsed.name, 'Extra Shot');
      expect(parsed.price, 3);
    });

    test('fromJson defaults missing fields', () {
      final parsed = CartAddOn.fromJson(const {});
      expect(parsed.name, '');
      expect(parsed.price, 0);
    });
  });

  group('CartLine', () {
    CartLine line({List<CartAddOn> addOns = const [], int quantity = 1}) {
      return CartLine(
        lineId: 'l1',
        itemId: 'item1',
        name: 'Latte',
        variant: 'iced',
        unitPrice: 10,
        addOns: addOns,
        quantity: quantity,
      );
    }

    test('addOnTotal sums add-on prices', () {
      final l = line(addOns: const [
        CartAddOn(name: 'Extra Shot', price: 3),
        CartAddOn(name: 'Syrup', price: 2),
      ]);
      expect(l.addOnTotal, 5);
    });

    test('lineTotal multiplies (unitPrice + addOnTotal) by quantity', () {
      final l = line(
        addOns: const [CartAddOn(name: 'Extra Shot', price: 3)],
        quantity: 3,
      );
      expect(l.lineTotal, (10 + 3) * 3);
    });

    test('lineTotal with no add-ons', () {
      final l = line(quantity: 2);
      expect(l.lineTotal, 20);
    });

    test('copyWith replaces only quantity', () {
      final original = line(quantity: 1);
      final updated = original.copyWith(quantity: 5);
      expect(updated.quantity, 5);
      expect(updated.lineId, original.lineId);
      expect(updated.name, original.name);
      expect(updated.unitPrice, original.unitPrice);
    });

    test('copyWith with no args keeps quantity unchanged', () {
      final original = line(quantity: 4);
      final updated = original.copyWith();
      expect(updated.quantity, 4);
    });

    test('toOrderLineJson shape', () {
      final l = line(
        addOns: const [CartAddOn(name: 'Syrup', price: 2)],
        quantity: 2,
      );
      final json = l.toOrderLineJson();
      expect(json['itemId'], 'item1');
      expect(json['variant'], 'iced');
      expect(json['quantity'], 2);
      expect(json['addOns'], [
        {'name': 'Syrup', 'price': 2},
      ]);
    });
  });
}
