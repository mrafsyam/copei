import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/currency.dart';
import '../../core/order_status_labels.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/status_pill.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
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

  static const _stepIcons = [
    Icons.inbox_rounded,
    Icons.local_cafe,
    Icons.notifications_active,
    Icons.emoji_events,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStatusProvider(orderId));
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.orderStatusTitle(orderId))),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.orderLoadError(error.toString()), textAlign: TextAlign.center),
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
    final l10n = AppLocalizations.of(context)!;
    final stepIndex = OrderStatusScreen._steps.indexOf(order.status);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (order.paymentStatus != 'Paid')
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warningBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.hourglass_top, color: AppColors.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.orderPaymentPending,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.inkSoft),
                  ),
                ),
                const SizedBox(width: 8),
                _PayNowButton(orderId: order.orderId),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < OrderStatusScreen._steps.length; i++)
                _StatusStepNode(
                  icon: OrderStatusScreen._stepIcons[i],
                  label: orderStatusLabel(l10n, OrderStatusScreen._steps[i]),
                  reached: stepIndex >= 0 && i <= stepIndex,
                  current: i == stepIndex,
                  isLast: i == OrderStatusScreen._steps.length - 1,
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.schedule, size: 18, color: AppColors.roast),
                  const SizedBox(width: 8),
                  Text(l10n.orderPickup, style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    order.pickupTime == 'ASAP' ? l10n.checkoutAsap : order.pickupTime,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  const Icon(Icons.receipt_long, size: 18, color: AppColors.roast),
                  const SizedBox(width: 8),
                  Text(l10n.orderItems, style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
              const SizedBox(height: 8),
              for (final line in order.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(l10n.checkoutLineItem(line.quantity, line.name, line.variant)),
                      ),
                      Text(formatMyr(line.lineTotal)),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Row(
                children: [
                  Text(l10n.commonTotal, style: Theme.of(context).textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    formatMyr(order.total),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(l10n.orderPaymentLabel),
                  StatusPill.forStatus(
                    order.paymentStatus,
                    label: paymentStatusLabel(l10n, order.paymentStatus),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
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
      child: _isLoading ? const ButtonSpinner() : Text(AppLocalizations.of(context)!.orderPayNow),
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

class _StatusStepNode extends StatelessWidget {
  const _StatusStepNode({
    required this.icon,
    required this.label,
    required this.reached,
    required this.current,
    required this.isLast,
  });

  final IconData icon;
  final String label;
  final bool reached;
  final bool current;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = reached ? AppColors.amberDark : AppColors.outline;
    return Expanded(
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Container(
                  width: current ? 44 : 36,
                  height: current ? 44 : 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: reached ? AppColors.amber : Colors.white,
                    border: Border.all(color: color, width: current ? 2.5 : 1.5),
                    boxShadow: current
                        ? [
                            BoxShadow(
                              color: AppColors.amber.withValues(alpha: 0.4),
                              blurRadius: 10,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    icon,
                    size: current ? 22 : 18,
                    color: reached ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                    color: reached ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
          if (!isLast)
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Container(width: 16, height: 2, color: color),
            ),
        ],
      ),
    );
  }
}
