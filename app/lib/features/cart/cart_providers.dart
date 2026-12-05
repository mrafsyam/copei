import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cart_models.dart';

class CartController extends Notifier<List<CartLine>> {
  @override
  List<CartLine> build() => [];

  void addItem(CartLine line) {
    state = [...state, line];
  }

  void removeLine(String lineId) {
    state = state.where((l) => l.lineId != lineId).toList();
  }

  void updateQuantity(String lineId, int quantity) {
    if (quantity <= 0) {
      removeLine(lineId);
      return;
    }
    state = [
      for (final l in state)
        if (l.lineId == lineId) l.copyWith(quantity: quantity) else l,
    ];
  }

  void clear() => state = [];

  /// Puts back the drinks of an order, so the customer can change it.
  void restore(List<CartLine> lines) => state = [...lines];
}

final cartControllerProvider = NotifierProvider<CartController, List<CartLine>>(
  CartController.new,
);

final cartSubtotalProvider = Provider<double>((ref) {
  return ref
      .watch(cartControllerProvider)
      .fold(0.0, (sum, l) => sum + l.lineTotal);
});

final cartItemCountProvider = Provider<int>((ref) {
  return ref
      .watch(cartControllerProvider)
      .fold(0, (sum, l) => sum + l.quantity);
});
