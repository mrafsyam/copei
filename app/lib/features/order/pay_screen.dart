import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/currency.dart';
import '../../core/navigation.dart';
import '../../core/outlet_info.dart';
import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../cart/cart_providers.dart';
import '../cart/cart_screen.dart';
import 'order_log.dart';
import 'pending_order.dart';
import 'qr_saver.dart';

/// Shown after checkout, and again from the home screen until the
/// customer starts a new order. Two steps in a fixed order: 1 pay by
/// DuitNow QR, 2 send the order on WhatsApp. Has its own URL (/pay) and
/// reads the order from the phone's storage, so it comes back even if
/// the browser reloads while the customer is in their banking app.
class PayScreen extends ConsumerWidget {
  const PayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final orderAsync = ref.watch(pendingOrderProvider);

    Widget message(String text) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/'),
              child: Text(l10n.payBackToMenu),
            ),
          ],
        ),
      ),
    );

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
        error: (error, _) => message(l10n.payLoadError(OutletInfo.phoneDisplay)),
        data: (order) => order == null ? message(l10n.payNoOrder) : _PayBody(order: order),
      ),
    );
  }
}

class _PayBody extends ConsumerWidget {
  const _PayBody({required this.order});

  final PendingOrder order;

  PendingOrderController _orders(WidgetRef ref) => ref.read(pendingOrderProvider.notifier);

  void _openWhatsApp(WidgetRef ref) {
    // Log to the Google Sheet once per order. Fire-and-forget: it never
    // waits on the network, so WhatsApp opens straight away.
    final logged = !order.loggedToSheet && logOrderToSheet(order);
    launchUrl(order.whatsAppUri, mode: LaunchMode.externalApplication);
    _orders(ref)
        .save(order.copyWith(whatsAppOpened: true, loggedToSheet: logged ? true : null))
        .ignore();
  }

  Future<void> _markSent(WidgetRef ref) async {
    await _orders(ref).save(order.copyWith(sentAt: DateTime.now()));
    // The order is with Copei now: the cart kept for editing can go.
    ref.read(cartControllerProvider.notifier).clear();
  }

  /// Puts the order back in the cart and opens it, so the customer can
  /// change it and check out again.
  void _editOrder(BuildContext context, WidgetRef ref) {
    if (order.cartLines.isNotEmpty) {
      ref.read(cartControllerProvider.notifier).replaceAll(order.cartLines);
    }
    context.go('/');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      rootNavigatorKey.currentState?.push(
        MaterialPageRoute<void>(builder: (_) => const CartScreen()),
      );
    });
  }

  Future<void> _startNewOrder(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    if (!order.isSent) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.payDiscardTitle),
          content: Text(l10n.payDiscardBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.payDiscardCancel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: Text(l10n.payDiscardConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await _orders(ref).clear();
    ref.read(cartControllerProvider.notifier).clear();
    if (context.mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final amount = formatMyr(order.total);

    final payState = order.isPaid ? _StepState.done : _StepState.active;
    final sendState = order.isSent
        ? _StepState.done
        : (order.isPaid ? _StepState.active : _StepState.locked);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        if (!order.isSent) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amberPale,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.amberDark),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppColors.roast),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.payNotSentWarning,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // Step 1: pay.
        _StepCard(
          number: 1,
          state: payState,
          title: order.isPaid ? l10n.payStepPaid(amount) : l10n.payStepPay,
          child: order.isPaid
              ? (order.isSent
                    ? null
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () =>
                              _orders(ref).save(order.copyWith(clearPaid: true)),
                          child: Text(l10n.payNotPaidYet),
                        ),
                      ))
              : _PayStepBody(order: order, onPaid: () {
                  _orders(ref).save(order.copyWith(paidAt: DateTime.now()));
                }),
        ),
        const SizedBox(height: 12),

        // Step 2: send on WhatsApp, once paid.
        _StepCard(
          number: 2,
          state: sendState,
          title: order.isSent ? l10n.payStepSent : l10n.payStepSend,
          child: switch (sendState) {
            _StepState.locked => Text(l10n.payStepSendLocked, style: theme.textTheme.bodyMedium),
            _StepState.done => Text(l10n.payConfirmNote, style: theme.textTheme.bodyMedium),
            _StepState.active => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.payAttachReceiptHint, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 12),
                if (!order.whatsAppOpened)
                  _WhatsAppButton(label: l10n.paySendOnWhatsApp, onPressed: () => _openWhatsApp(ref))
                else ...[
                  Text(l10n.payDidYouSend, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () => _markSent(ref),
                    icon: const Icon(Icons.check),
                    label: Text(l10n.payYesSent),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _openWhatsApp(ref),
                    icon: const Icon(Icons.chat_outlined),
                    label: Text(l10n.payOpenWhatsAppAgain),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ],
              ],
            ),
          },
        ),
        const SizedBox(height: 14),

        // What they ordered, to check against the WhatsApp message.
        _Card(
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
              Text(l10n.payOrderFor(order.name, order.phone)),
              Text(l10n.payPickup(order.pickup)),
              if (!order.isSent) ...[
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => _editOrder(context, ref),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l10n.payEditOrder),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        if (order.isSent)
          FilledButton(
            onPressed: () => _startNewOrder(context, ref),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: Text(l10n.payStartNewOrder),
          )
        else
          TextButton(
            onPressed: () => _startNewOrder(context, ref),
            child: Text(l10n.payStartNewOrder),
          ),
      ],
    );
  }
}

/// Step 1's content: the amount, the QR, how to pay from this same
/// phone, and "I've paid".
class _PayStepBody extends StatelessWidget {
  const _PayStepBody({required this.order, required this.onPaid});

  final PendingOrder order;
  final VoidCallback onPaid;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final samePhoneSteps = [
      l10n.paySamePhoneStep1,
      l10n.paySamePhoneStep2,
      l10n.paySamePhoneStep3,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The QR has no amount in it, so make the total impossible to
        // miss and easy to copy.
        Row(
          children: [
            Expanded(
              child: Text(
                formatMyr(order.total),
                style: theme.textTheme.headlineMedium?.copyWith(fontSize: 30),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: order.total.toStringAsFixed(2)));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.payAmountCopied)),
                );
              },
              icon: const Icon(Icons.copy, size: 18),
              label: Text(l10n.payCopyAmount),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Image.asset(duitNowQrAsset, semanticLabel: l10n.payQrSemantic),
          ),
        ),
        const SizedBox(height: 6),
        Text(l10n.payQrNote, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () async {
            final saved = await saveDuitNowQr();
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(saved ? l10n.payQrSaved : l10n.payQrScreenshot)),
            );
          },
          icon: const Icon(Icons.download),
          label: Text(l10n.paySaveQr),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.creamLight,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.paySamePhoneTitle, style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              )),
              const SizedBox(height: 8),
              for (var i = 0; i < samePhoneSteps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 22,
                        child: Text(
                          '${i + 1}.',
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          samePhoneSteps[i],
                          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.ink),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: onPaid,
          icon: const Icon(Icons.check),
          label: Text(l10n.payIvePaid),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        ),
      ],
    );
  }
}

class _WhatsAppButton extends StatelessWidget {
  const _WhatsAppButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.chat),
      label: Text(label),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: AppColors.whatsApp,
        foregroundColor: Colors.white,
      ),
    );
  }
}

enum _StepState { active, done, locked }

/// One numbered step on the Pay screen. The number turns into a check
/// once done; a locked step is dimmed until the one before it is done.
class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.state,
    required this.title,
    this.child,
  });

  final int number;
  final _StepState state;
  final String title;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final active = state == _StepState.active;
    final locked = state == _StepState.locked;

    final marker = Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: switch (state) {
          _StepState.active => AppColors.amber,
          _StepState.done => AppColors.ink,
          _StepState.locked => Colors.white,
        },
        border: Border.all(color: locked ? AppColors.outline : AppColors.ink, width: 1.5),
      ),
      child: state == _StepState.done
          ? const Icon(Icons.check, size: 18, color: Colors.white)
          : Text(
              '$number',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: locked ? AppColors.inkSoft : AppColors.ink,
              ),
            ),
    );

    return Semantics(
      container: true,
      label: '${l10n.payStepNumber(number)}${state == _StepState.done ? ', ${l10n.payStepDone}' : ''}',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: locked ? AppColors.creamLight : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: active
              ? Border.all(color: AppColors.ink, width: 1.5)
              : Border.all(color: AppColors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                marker,
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      color: locked ? AppColors.inkSoft : AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
            if (child != null) ...[
              const SizedBox(height: 12),
              child!,
            ],
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: child,
    );
  }
}
