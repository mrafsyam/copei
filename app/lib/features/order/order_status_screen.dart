import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/widgets/button_spinner.dart';
import '../auth/auth_providers.dart';
import 'order_models.dart';
import 'order_providers.dart';

/// Doubles as the order confirmation screen (shown right after checkout,
/// while status is still "Received") and the live tracking / receipt
/// screen — one screen instead of three, since they show the same data at
/// different points in the order's life. Reachable at `/order/:orderId`
/// so the URL itself is the "shareable tracking link" guests can bookmark
/// or reopen (see requirements.md §3.6).
class OrderStatusScreen extends ConsumerWidget {
  const OrderStatusScreen({super.key, required this.orderId});

  final String orderId;

  static const _steps = [
    OrderStatus.received,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.completed,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStatusProvider(orderId));

    return Scaffold(
      appBar: AppBar(title: Text('Order $orderId')),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load this order: $error', textAlign: TextAlign.center),
          ),
        ),
        data: (order) => _OrderStatusBody(order: order),
      ),
    );
  }
}

class _OrderStatusBody extends StatelessWidget {
  const _OrderStatusBody({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) {
    final stepIndex = OrderStatusScreen._steps.indexOf(order.status);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (order.paymentStatus != 'Paid')
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Payment pending — this order is not confirmed yet.'),
                  ),
                  const SizedBox(width: 8),
                  _PayNowButton(orderId: order.orderId),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        for (var i = 0; i < OrderStatusScreen._steps.length; i++)
          _StatusStepTile(
            label: _labelFor(OrderStatusScreen._steps[i]),
            reached: stepIndex >= 0 && i <= stepIndex,
            isLast: i == OrderStatusScreen._steps.length - 1,
          ),
        const SizedBox(height: 16),
        Text('Pickup', style: Theme.of(context).textTheme.titleMedium),
        Text(order.pickupTime),
        const SizedBox(height: 16),
        Text('Items', style: Theme.of(context).textTheme.titleMedium),
        for (final line in order.items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${line.quantity}× ${line.name} (${line.variant})'),
            trailing: Text('RM${line.lineTotal.toStringAsFixed(2)}'),
          ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Total', style: Theme.of(context).textTheme.titleMedium),
          trailing: Text(
            'RM${order.total.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }

  String _labelFor(OrderStatus status) {
    switch (status) {
      case OrderStatus.received:
        return 'Received';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready for pickup';
      case OrderStatus.completed:
        return 'Completed';
      case OrderStatus.unknown:
        return 'Unknown';
    }
  }
}

/// Handles both the first payment attempt (if the checkout-time payment
/// link failed to open) and retrying after a failed/abandoned payment —
/// both just create a fresh HitPay payment request for the same
/// already-existing order, so there's no risk of a duplicate order or a
/// double charge (see requirements.md Phase 5: "without double-charging
/// or losing the cart").
class _PayNowButton extends ConsumerStatefulWidget {
  const _PayNowButton({required this.orderId});

  final String orderId;

  @override
  ConsumerState<_PayNowButton> createState() => _PayNowButtonState();
}

class _PayNowButtonState extends ConsumerState<_PayNowButton> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: _isLoading ? null : _pay,
      child: _isLoading ? const ButtonSpinner() : const Text('Pay now'),
    );
  }

  Future<void> _pay() async {
    setState(() => _isLoading = true);
    try {
      final result = await ref
          .read(apiClientProvider)
          .createPayment(widget.orderId);
      final paymentUrl = result['paymentUrl'] as String?;
      if (paymentUrl == null) return;
      await launchUrl(
        Uri.parse(paymentUrl),
        mode: LaunchMode.externalApplication,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _StatusStepTile extends StatelessWidget {
  const _StatusStepTile({
    required this.label,
    required this.reached,
    required this.isLast,
  });

  final String label;
  final bool reached;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = reached
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.outline;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              reached ? Icons.check_circle : Icons.radio_button_unchecked,
              color: color,
            ),
            if (!isLast) Container(width: 2, height: 24, color: color),
          ],
        ),
        const SizedBox(width: 12),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}
