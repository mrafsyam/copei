import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../order/checkout_screen.dart';
import 'cart_models.dart';
import 'cart_providers.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lines = ref.watch(cartControllerProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cartTitle)),
      body: lines.isEmpty
          ? EmptyState(
              title: l10n.cartEmptyTitle,
              subtitle: l10n.cartEmptySubtitle,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final line in lines) _CartLineTile(line: line),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: AppColors.outline, width: 1.5),
                  ),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.cartAddAnother),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.schedule, size: 16, color: AppColors.inkSoft),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.checkoutOutletHours(l10n.outletHours),
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: lines.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.cartSubtotal,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          formatMyr(subtotal),
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontSize: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const CheckoutScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(l10n.cartCheckout),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _CartLineTile extends ConsumerWidget {
  const _CartLineTile({required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final addOnLabel = line.addOnLabel;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryAvatar(category: '', itemId: line.itemId, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (addOnLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    addOnLabel,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  formatMyr(line.lineTotal),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.roast,
                  ),
                ),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.amberPale,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Full 48px tap targets.
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, size: 22),
                  color: AppColors.roast,
                  tooltip: l10n.a11yDecreaseQuantity,
                  onPressed: () => ref
                      .read(cartControllerProvider.notifier)
                      .updateQuantity(line.lineId, line.quantity - 1),
                ),
                Text('${line.quantity}', style: const TextStyle(fontWeight: FontWeight.w700)),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, size: 22),
                  color: AppColors.roast,
                  tooltip: l10n.a11yIncreaseQuantity,
                  onPressed: () => ref
                      .read(cartControllerProvider.notifier)
                      .updateQuantity(line.lineId, line.quantity + 1),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
