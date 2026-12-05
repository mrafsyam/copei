import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/currency.dart';
import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'order_log.dart';
import 'pending_order.dart';
import 'qr_saver.dart';

/// Shown right after Place order, and again from the home screen until the
/// customer starts a new order. Has its own URL (/pay) and reads the order
/// from the phone's storage, so it comes back even if the browser reloads
/// while the customer is in their banking app.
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
        error: (error, _) => const SizedBox.shrink(),
        data: (order) {
          if (order == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.payNoOrder, textAlign: TextAlign.center),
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
          return _PayBody(order: order);
        },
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
        // 1. The warning that matters most: nothing has been sent yet.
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Send order on WhatsApp: works before or after paying.
        FilledButton.icon(
          onPressed: () {
            // Log to the Google Sheet once per order. Fire-and-forget: it
            // never waits on the network, so WhatsApp opens straight away.
            final logged = !order.loggedToSheet && logOrderToSheet(order);
            launchUrl(order.whatsAppUri, mode: LaunchMode.externalApplication);
            if (logged) {
              ref
                  .read(pendingOrderProvider.notifier)
                  .save(order.copyWith(loggedToSheet: true))
                  .ignore();
            }
          },
          icon: const Icon(Icons.chat),
          label: Text(l10n.paySendOnWhatsApp),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            backgroundColor: AppColors.whatsApp,
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.payAttachReceiptHint,
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),

        // 3. Amount: the QR has no amount in it, so make the total
        // impossible to miss and easy to copy.
        _Card(
          child: Column(
            children: [
              Text(l10n.payAmountLabel, style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                formatMyr(order.total),
                style: theme.textTheme.headlineMedium?.copyWith(fontSize: 34),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: order.total.toStringAsFixed(2)),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.payAmountCopied)));
                },
                icon: const Icon(Icons.copy, size: 18),
                label: Text(l10n.payCopyAmount),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. The QR, with how to scan it from the same phone.
        _Card(
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Image.asset(
                  duitNowQrAsset,
                  semanticLabel: l10n.payQrSemantic,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  final saved = await saveDuitNowQr();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        saved ? l10n.payQrSaved : l10n.payQrScreenshot,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.download, size: 18),
                label: Text(l10n.paySaveQr),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.paySamePhoneHint,
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 5. What they ordered, to check against the WhatsApp message.
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                icon: Icons.receipt_long,
                title: l10n.checkoutOrderSummary,
              ),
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
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          l10n.payConfirmNote,
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        TextButton(
          onPressed: () async {
            await ref.read(pendingOrderProvider.notifier).clear();
            if (context.mounted) context.go('/');
          },
          child: Text(l10n.payStartNewOrder),
        ),
      ],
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
