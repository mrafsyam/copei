import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/currency.dart';
import '../../core/order_status_labels.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_pill.dart';
import '../../l10n/gen/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.orderHistoryTitle)),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(l10n.orderHistoryLoadError(error.toString()))),
        data: (orders) {
          if (orders.isEmpty) {
            return EmptyState(
              icon: Icons.receipt_long,
              title: l10n.orderHistoryEmptyTitle,
              subtitle: l10n.orderHistoryEmptySubtitle,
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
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
                        l10n.orderHistoryItemsCount(order.items.length, formatMyr(order.total)),
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                      ),
                      const SizedBox(height: 8),
                      StatusPill.forStatus(
                        orderStatusCanonical(order.status),
                        label: orderStatusLabel(l10n, order.status),
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: onReorder,
                      icon: const Icon(Icons.replay, color: AppColors.roast),
                      tooltip: l10n.orderHistoryReorder,
                    ),
                    Text(
                      l10n.orderHistoryReorder,
                      style: const TextStyle(fontSize: 10, color: AppColors.inkSoft),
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
