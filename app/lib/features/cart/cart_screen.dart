import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../menu/item_detail_screen.dart';
import '../menu/menu_providers.dart';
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
    final theme = Theme.of(context);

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
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  // Back to the menu, which sits under the cart.
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.cartAddAnother),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 18, color: AppColors.roast),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.checkoutOutletHours(l10n.outletHours),
                        style: theme.textTheme.bodyMedium,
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
                        Text(l10n.cartSubtotal, style: theme.textTheme.titleMedium),
                        Text(
                          formatMyr(subtotal),
                          style: theme.textTheme.headlineMedium?.copyWith(fontSize: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const CheckoutScreen()),
                      ),
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(l10n.cartCheckout),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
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

  /// Opens the drink's page with this line's choices, to change them.
  void _edit(BuildContext context, WidgetRef ref) {
    final item = ref.read(menuProvider).where((i) => i.itemId == line.itemId).firstOrNull;
    if (item == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(item: item, editing: line)),
    );
  }

  /// Going below 1 removes the line; Undo puts it back where it was.
  void _decrement(BuildContext context, WidgetRef ref) {
    final cart = ref.read(cartControllerProvider.notifier);
    if (line.quantity > 1) {
      cart.updateQuantity(line.lineId, line.quantity - 1);
      return;
    }
    final index = ref.read(cartControllerProvider).indexWhere((l) => l.lineId == line.lineId);
    cart.removeLine(line.lineId);
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.cartRemoved(line.title)),
          persist: false,
          action: SnackBarAction(
            label: l10n.cartUndo,
            textColor: AppColors.amber,
            onPressed: () => cart.restoreLine(line, index),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final addOnLabel = line.addOnLabel;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _edit(context, ref),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CategoryAvatar(category: '', itemId: line.itemId, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    button: true,
                    hint: l10n.cartEditLine(line.name),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.title, style: Theme.of(context).textTheme.titleMedium),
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
                ),
                // Full-size (48px) buttons: this is used one-handed.
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.amberPale,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        color: AppColors.roast,
                        tooltip: l10n.a11yDecreaseQuantity,
                        onPressed: () => _decrement(context, ref),
                      ),
                      Text(
                        '${line.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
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
          ),
        ),
      ),
    );
  }
}
