import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_pill.dart';
import '../../theme/app_colors.dart';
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
            return const EmptyState(
              icon: Icons.receipt_long,
              title: "You haven't placed any orders yet.",
              subtitle: 'Your past orders will show up here for easy reordering.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final order in orders) _OrderTile(order: order, onReorder: () => _reorder(context, ref, order)),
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

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onReorder});

  final OrderSummary order;
  final VoidCallback onReorder;

  String get _statusLabel {
    switch (order.status) {
      case OrderStatus.received:
        return 'Received';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.unknown:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => context.push('/order/${order.orderId}'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.orderId, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        '${order.items.length} item(s) — RM${order.total.toStringAsFixed(2)}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                      ),
                      const SizedBox(height: 8),
                      StatusPill.forStatus(_statusLabel),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: onReorder,
                      icon: const Icon(Icons.replay, color: AppColors.roast),
                      tooltip: 'Reorder',
                    ),
                    const Text(
                      'Reorder',
                      style: TextStyle(fontSize: 10, color: AppColors.inkSoft),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
