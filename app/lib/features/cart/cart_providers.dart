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

  /// Puts back a line removed by mistake (the cart's Undo), at its old
  /// position.
  void restoreLine(CartLine line, int index) {
    if (state.any((l) => l.lineId == line.lineId)) return;
    final lines = [...state];
    lines.insert(index.clamp(0, lines.length), line);
    state = lines;
  }

  /// Swaps a line for its edited version, keeping its place in the cart.
  void replaceLine(String lineId, CartLine line) {
    state = [for (final l in state) l.lineId == lineId ? line : l];
  }

  /// Replaces the whole cart, e.g. with a placed order's lines when the
  /// customer taps Edit order on the Pay screen.
  void replaceAll(List<CartLine> lines) => state = [...lines];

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
