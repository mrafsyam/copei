import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../cart/cart_models.dart';
import '../cart/cart_providers.dart';
import '../cart/cart_screen.dart';
import 'order_models.dart';
import 'order_providers.dart';

/// Members only — guest orders aren't tied to an account, so there's
/// nothing to list for a signed-out user. See requirements.md §3.6.
class OrderHistoryScreen extends ConsumerWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(memberOrdersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Order History')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Could not load orders: $error')),
        data: (orders) {
          if (orders.isEmpty) {
            return const Center(child: Text("You haven't placed any orders yet."));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final order in orders)
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text(order.orderId),
                    subtitle: Text(
                      '${order.items.length} item(s) — RM${order.total.toStringAsFixed(2)}',
                    ),
                    trailing: TextButton(
                      onPressed: () => _reorder(context, ref, order),
                      child: const Text('Reorder'),
                    ),
                    onTap: () => context.push('/order/${order.orderId}'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _reorder(BuildContext context, WidgetRef ref, OrderSummary order) {
    final cart = ref.read(cartControllerProvider.notifier);
    for (final line in order.items) {
      cart.addItem(
        CartLine(
          lineId: DateTime.now().microsecondsSinceEpoch.toString(),
          itemId: line.itemId,
          name: line.name,
          variant: line.variant,
          unitPrice: line.unitPrice,
          addOns: line.addOns,
          quantity: line.quantity,
        ),
      );
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CartScreen()));
  }
}
