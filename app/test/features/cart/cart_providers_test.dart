import 'package:copei_coffee/features/cart/cart_models.dart';
import 'package:copei_coffee/features/cart/cart_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

CartLine _makeLine(String id, {double unitPrice = 10, int quantity = 1}) {
  return CartLine(
    lineId: id,
    itemId: 'item-$id',
    name: 'Item $id',
    variant: 'iced',
    unitPrice: unitPrice,
    addOns: const [],
    quantity: quantity,
  );
}

void main() {
  group('CartController', () {
    test('starts empty', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(cartControllerProvider), isEmpty);
    });

    test('addItem appends a line', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(cartControllerProvider.notifier).addItem(_makeLine('a'));
      expect(container.read(cartControllerProvider), hasLength(1));
    });

    test('removeLine removes only the matching line', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addItem(_makeLine('a'));
      notifier.addItem(_makeLine('b'));
      notifier.removeLine('a');
      final state = container.read(cartControllerProvider);
      expect(state, hasLength(1));
      expect(state.single.lineId, 'b');
    });

    test('updateQuantity updates the matching line only', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addItem(_makeLine('a', quantity: 1));
      notifier.addItem(_makeLine('b', quantity: 1));
      notifier.updateQuantity('a', 4);
      final state = container.read(cartControllerProvider);
      expect(state.firstWhere((l) => l.lineId == 'a').quantity, 4);
      expect(state.firstWhere((l) => l.lineId == 'b').quantity, 1);
    });

    test('updateQuantity to zero or below removes the line', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addItem(_makeLine('a'));
      notifier.updateQuantity('a', 0);
      expect(container.read(cartControllerProvider), isEmpty);
    });

    test('clear empties the cart', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addItem(_makeLine('a'));
      notifier.addItem(_makeLine('b'));
      notifier.clear();
      expect(container.read(cartControllerProvider), isEmpty);
    });
  });

  group('cartSubtotalProvider', () {
    test('sums lineTotal across all lines', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addItem(_makeLine('a', unitPrice: 10, quantity: 2));
      notifier.addItem(_makeLine('b', unitPrice: 5, quantity: 3));
      expect(container.read(cartSubtotalProvider), 20 + 15);
    });

    test('is zero for an empty cart', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(cartSubtotalProvider), 0);
    });
  });

  group('cartItemCountProvider', () {
    test('sums quantities across all lines', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(cartControllerProvider.notifier);
      notifier.addItem(_makeLine('a', quantity: 2));
      notifier.addItem(_makeLine('b', quantity: 3));
      expect(container.read(cartItemCountProvider), 5);
    });
  });
}
