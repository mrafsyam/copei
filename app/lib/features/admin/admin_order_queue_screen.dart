import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api_client.dart';
import '../auth/auth_providers.dart';
import 'admin_models.dart';
import 'admin_providers.dart';

const _statusFlow = ['Received', 'Preparing', 'Ready', 'Completed'];

class AdminOrderQueueScreen extends ConsumerWidget {
  const AdminOrderQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(adminOrdersProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Queue'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminOrdersProvider),
          ),
        ],
      ),
      body: orders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Failed to load orders: $error')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('No orders yet.'));
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) => _OrderTile(order: list[index]),
          );
        },
      ),
    );
  }
}

class _OrderTile extends ConsumerStatefulWidget {
  const _OrderTile({required this.order});

  final AdminOrderSummary order;

  @override
  ConsumerState<_OrderTile> createState() => _OrderTileState();
}

class _OrderTileState extends ConsumerState<_OrderTile> {
  bool _isBusy = false;

  Future<void> _updateStatus(String newStatus) async {
    final staff = ref.read(adminStaffInfoProvider).value;
    if (staff == null) return;
    setState(() => _isBusy = true);
    try {
      await ref.read(apiClientProvider).updateOrderStatus(
            staffEmail: staff.email,
            orderId: widget.order.orderId,
            orderStatus: newStatus,
          );
      ref.invalidate(adminOrdersProvider);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _refund() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Refund order?'),
        content: Text(
          'This refunds ${widget.order.orderId} in full via HitPay and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Refund'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(apiClientProvider).refundOrder(widget.order.orderId);
      ref.invalidate(adminOrdersProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Refund issued.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final currentIndex = _statusFlow.indexOf(order.orderStatus);
    final nextStatus = currentIndex >= 0 && currentIndex < _statusFlow.length - 1
        ? _statusFlow[currentIndex + 1]
        : null;
    final customerLabel = order.customerType == 'member'
        ? 'Member ${order.memberId}'
        : '${order.customerName} (${order.customerPhone})';

    return ListTile(
      title: Text('${order.orderId} · RM${order.total.toStringAsFixed(2)}'),
      subtitle: Text(
        '$customerLabel\n'
        '${order.orderStatus} · ${order.paymentStatus} · '
        'pickup ${DateFormat('d MMM, h:mm a').format(DateTime.tryParse(order.pickupTime)?.toLocal() ?? order.createdAt)}',
      ),
      isThreeLine: true,
      trailing: _isBusy
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (nextStatus != null)
                  TextButton(
                    onPressed: () => _updateStatus(nextStatus),
                    child: Text('Mark $nextStatus'),
                  ),
                if (order.paymentStatus == 'Paid')
                  IconButton(
                    icon: const Icon(Icons.undo),
                    tooltip: 'Refund',
                    onPressed: _refund,
                  ),
              ],
            ),
    );
  }
}
