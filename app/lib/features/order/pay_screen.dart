import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/currency.dart';
import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../cart/cart_providers.dart';
import 'order_log.dart';
import 'pending_order.dart';
import 'qr_saver.dart';

/// Shown right after "Continue to payment", and again from the home screen
/// until the customer starts a new order. Two fixed steps: 1 Pay by DuitNow
/// QR, then 2 Send the order and receipt on WhatsApp. Has its own URL
/// (/pay) and reads the order from the phone's storage, so it comes back
/// even if the browser reloads while the customer is in their banking app.
class PayScreen extends ConsumerWidget {
  const PayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final orderAsync = ref.watch(pendingOrderProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.payTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: l10n.a11yBack,
          onPressed: () => context.go('/'),
        ),
      ),
      body: orderAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _MessageAndBack(message: l10n.payLoadError),
        data: (order) {
          if (order == null) return _MessageAndBack(message: l10n.payNoOrder);
          if (order.isSent) return _SentBody(order: order);
          return _PayBody(order: order);
        },
      ),
    );
  }
}

class _MessageAndBack extends StatelessWidget {
  const _MessageAndBack({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/'),
              child: Text(l10n.payBackToMenu),
            ),
          ],
        ),
      ),
    );
  }
}

class _PayBody extends ConsumerWidget {
  const _PayBody({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _StepTracker(order: order),
        const SizedBox(height: 14),
        order.isPaid ? _PaidStep(order: order) : _PayStep(order: order),
        const SizedBox(height: 14),
        _SendStep(order: order),
        const SizedBox(height: 14),
        _OrderSummary(order: order),
        const SizedBox(height: 14),
        Text(
          l10n.payConfirmNote,
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            // Changing the order is only safe before money has moved.
            if (!order.isPaid)
              TextButton.icon(
                onPressed: () => _editOrder(context, ref),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.payEditOrder),
              ),
            TextButton(
              onPressed: () => _confirmStartNewOrder(context, ref),
              child: Text(l10n.payStartNewOrder),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _editOrder(BuildContext context, WidgetRef ref) async {
    if (order.cartLines.isNotEmpty) {
      ref.read(cartControllerProvider.notifier).restore(order.cartLines);
    }
    await ref.read(pendingOrderProvider.notifier).clear();
    if (context.mounted) context.go('/cart');
  }

  Future<void> _confirmStartNewOrder(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final startNew = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.payNewOrderTitle),
        content: Text(l10n.payNewOrderBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.payNewOrderKeep),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.payNewOrderConfirm),
          ),
        ],
      ),
    );
    if (startNew != true) return;
    await ref.read(pendingOrderProvider.notifier).clear();
    ref.read(cartControllerProvider.notifier).clear();
    if (context.mounted) context.go('/');
  }
}

/// "1 Pay  —  2 Send", with the current step highlighted and finished
/// steps ticked.
class _StepTracker extends StatelessWidget {
  const _StepTracker({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: _StepPill(
            number: 1,
            label: l10n.payStepPay,
            done: order.isPaid,
            active: !order.isPaid,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StepPill(
            number: 2,
            label: l10n.payStepSend,
            done: order.isSent,
            active: order.isPaid,
          ),
        ),
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.number,
    required this.label,
    required this.done,
    required this.active,
  });

  final int number;
  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final foreground = active || done ? AppColors.cream : AppColors.inkSoft;
    final state = done
        ? l10n.payStepDone
        : active
        ? l10n.payStepCurrent
        : l10n.payStepLater;
    return Semantics(
      label: '$number. $label, $state',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: done ? AppColors.success : (active ? AppColors.ink : Colors.white),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: done ? AppColors.success : (active ? AppColors.ink : AppColors.outline),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            done
                ? Icon(Icons.check_circle, size: 18, color: foreground)
                : Text(
                    '$number',
                    style: TextStyle(fontWeight: FontWeight.w900, color: foreground),
                  ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 1 while unpaid: the amount, the QR, and how to pay from the same
/// phone, which is how most customers order.
class _PayStep extends ConsumerWidget {
  const _PayStep({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final amount = formatMyr(order.total);

    return _Card(
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.payStep1Title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          // The QR has no amount in it, so make the total impossible to
          // miss and easy to copy.
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.payAmountLabel, style: theme.textTheme.bodyMedium),
                    Text(
                      amount,
                      style: theme.textTheme.headlineMedium?.copyWith(fontSize: 30),
                    ),
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: order.total.toStringAsFixed(2)),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.payAmountCopied)),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                icon: const Icon(Icons.copy, size: 18),
                label: Text(l10n.payCopyAmount),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Image.asset(duitNowQrAsset, semanticLabel: l10n.payQrSemantic),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () async {
              final saved = await saveDuitNowQr();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(saved ? l10n.payQrSaved : l10n.payQrScreenshot)),
              );
            },
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.download),
            label: Text(l10n.paySaveQr),
          ),
          const SizedBox(height: 14),
          _NumberedStep(number: 1, text: l10n.payHowTo1),
          _NumberedStep(number: 2, text: l10n.payHowTo2),
          _NumberedStep(number: 3, text: l10n.payHowTo3(amount)),
          const SizedBox(height: 4),
          Text(l10n.payOtherPhoneHint, style: theme.textTheme.bodySmall),
          const Divider(height: 28),
          OutlinedButton.icon(
            onPressed: () => ref
                .read(pendingOrderProvider.notifier)
                .save(order.copyWith(stage: OrderStage.paid)),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.check),
            label: Text(l10n.payIvePaid),
          ),
        ],
      ),
    );
  }
}

class _NumberedStep extends StatelessWidget {
  const _NumberedStep({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppColors.amberPale,
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.roast,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(text, style: const TextStyle(color: AppColors.ink)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Step 1 once paid: a single line, with a way back in case "I've paid"
/// was tapped by mistake.
class _PaidStep extends ConsumerWidget {
  const _PaidStep({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return _Card(
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.payPaidLine(formatMyr(order.total)),
              style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
          ),
          TextButton(
            onPressed: () => ref
                .read(pendingOrderProvider.notifier)
                .save(order.copyWith(stage: OrderStage.placed)),
            child: Text(l10n.payNotPaidYet),
          ),
        ],
      ),
    );
  }
}

/// Step 2: locked until paid, then the WhatsApp button, then "Did you
/// press Send?" once WhatsApp has been opened.
class _SendStep extends ConsumerWidget {
  const _SendStep({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final controller = ref.read(pendingOrderProvider.notifier);

    if (!order.isPaid) {
      return _Card(
        child: Row(
          children: [
            const Icon(Icons.lock_outline, color: AppColors.inkSoft),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.payStep2Title,
                    style: theme.textTheme.titleMedium?.copyWith(color: AppColors.inkSoft),
                  ),
                  Text(l10n.payStep2Locked, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final asking = order.stage == OrderStage.whatsAppOpened;
    return _Card(
      highlighted: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.payStep2Title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.payStep2Body, style: const TextStyle(color: AppColors.ink)),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              // Log to the Google Sheet once per order. Fire-and-forget: it
              // never waits on the network, so WhatsApp opens straight away.
              final logged = !order.loggedToSheet && logOrderToSheet(order);
              launchUrl(order.whatsAppUri, mode: LaunchMode.externalApplication);
              controller
                  .save(order.copyWith(
                    stage: OrderStage.whatsAppOpened,
                    loggedToSheet: order.loggedToSheet || logged,
                  ))
                  .ignore();
            },
            icon: const Icon(Icons.chat),
            label: Text(l10n.paySendOnWhatsApp),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: AppColors.whatsApp,
              foregroundColor: Colors.white,
            ),
          ),
          if (asking) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.amberPale,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.amberDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.payDidYouSend,
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () =>
                              controller.save(order.copyWith(stage: OrderStage.paid)),
                          child: Text(l10n.payNotYet),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            await controller.save(order.copyWith(stage: OrderStage.sent));
                            // The order is with Copei now: the cart has done its job.
                            ref.read(cartControllerProvider.notifier).clear();
                          },
                          child: Text(l10n.payYesSent),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// After the customer says they pressed Send: nothing left to do but wait
/// for Copei on WhatsApp.
class _SentBody extends ConsumerWidget {
  const _SentBody({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      children: [
        _StepTracker(order: order),
        const SizedBox(height: 24),
        const Icon(Icons.check_circle, color: AppColors.success, size: 64),
        const SizedBox(height: 12),
        Text(
          l10n.paySentTitle,
          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 24),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.paySentBody,
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        _OrderSummary(order: order),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () async {
            await ref.read(pendingOrderProvider.notifier).clear();
            if (context.mounted) context.go('/');
          },
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(l10n.payStartNewOrderShort),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => launchUrl(order.whatsAppUri, mode: LaunchMode.externalApplication),
          child: Text(l10n.paySendAgain),
        ),
      ],
    );
  }
}

/// What they ordered, to check against the WhatsApp message.
class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(icon: Icons.receipt_long, title: l10n.checkoutOrderSummary),
          for (final line in order.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${line.quantity}x ${line.title}'),
                        if (line.addOnLabel != null)
                          Text(
                            line.addOnLabel!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.inkSoft,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(formatMyr(line.lineTotal)),
                ],
              ),
            ),
          const Divider(),
          Row(
            children: [
              Text(l10n.commonTotal, style: theme.textTheme.titleMedium),
              const Spacer(),
              Text(formatMyr(order.total), style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 6),
          Text(l10n.payOrderFor(order.name, order.phone)),
          Text(l10n.payPickup(order.pickup)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.highlighted = false});

  final Widget child;

  /// The step the customer is on gets a stronger border.
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: highlighted ? AppColors.ink : AppColors.outline,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: child,
    );
  }
}
