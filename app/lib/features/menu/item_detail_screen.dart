import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/copei_icons.dart';
import '../cart/cart_models.dart';
import '../cart/cart_providers.dart';
import 'menu_models.dart';

class ItemDetailScreen extends ConsumerStatefulWidget {
  const ItemDetailScreen({super.key, required this.item});

  final MenuItem item;

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  late String _variant;
  final Set<String> _selectedAddOnNames = {};
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _variant = widget.item.priceIced != null ? 'iced' : 'hot';
  }

  double get _unitPrice =>
      _variant == 'iced' ? widget.item.priceIced! : widget.item.priceHot!;

  List<CartAddOn> get _selectedAddOns =>
      addOnCatalog.where((a) => _selectedAddOnNames.contains(a.name)).toList();

  double get _totalPrice =>
      (_unitPrice + _selectedAddOns.fold(0.0, (s, a) => s + a.price)) *
      _quantity;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final hasBothVariants = item.priceIced != null && item.priceHot != null;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Column(
        children: [
          _ItemHero(item: item),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              children: [
                if (item.description.isNotEmpty) ...[
                  Text(
                    item.description,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 20),
                ],
                if (hasBothVariants) ...[
                  Text(l10n.itemTemperature, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'iced',
                        icon: const Icon(Icons.ac_unit, size: 16),
                        label: Text(l10n.itemVariantIced(formatMyr(item.priceIced!))),
                      ),
                      ButtonSegment(
                        value: 'hot',
                        icon: const Icon(Icons.local_fire_department, size: 16),
                        label: Text(l10n.itemVariantHot(formatMyr(item.priceHot!))),
                      ),
                    ],
                    selected: {_variant},
                    onSelectionChanged: (selection) =>
                        setState(() => _variant = selection.first),
                  ),
                  const SizedBox(height: 24),
                ],
                Text(l10n.itemAddOns, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                for (final addOn in addOnCatalog) _AddOnTile(
                  addOn: addOn,
                  selected: _selectedAddOnNames.contains(addOn.name),
                  onChanged: (checked) => setState(() {
                    if (checked) {
                      _selectedAddOnNames.add(addOn.name);
                    } else {
                      _selectedAddOnNames.remove(addOn.name);
                    }
                  }),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Text(l10n.itemQuantity, style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    _QuantityStepper(
                      quantity: _quantity,
                      onDecrement: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      onIncrement: () => setState(() => _quantity++),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: FilledButton(
                onPressed: _addToCart,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                ),
                child: Text(l10n.itemAddToCart(formatMyr(_totalPrice))),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addToCart() {
    ref.read(cartControllerProvider.notifier).addItem(
      CartLine(
        lineId: DateTime.now().microsecondsSinceEpoch.toString(),
        itemId: widget.item.itemId,
        name: widget.item.name,
        variant: _variant,
        unitPrice: _unitPrice,
        addOns: _selectedAddOns,
        quantity: _quantity,
      ),
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.itemAddedSnackbar(widget.item.name)),
      ),
    );
  }
}

/// The item's real product photo (cropped from the menu board), ringed
/// and shadowed to sit nicely on the hero gradient — null when this item
/// has no bundled photo (see [itemPhotoAsset]), so the hero falls back
/// to the category icon instead.
Widget? _itemPhoto(MenuItem item) {
  final asset = itemPhotoAsset(item.itemId);
  if (asset == null) return null;
  return Container(
    width: 128,
    height: 128,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 3),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.25),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: ClipOval(
      child: Image.asset(asset, fit: BoxFit.cover),
    ),
  );
}

class _ItemHero extends StatelessWidget {
  const _ItemHero({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      height: 200,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Align(
              alignment: Alignment.center,
              child: _itemPhoto(item) ?? Icon(
                categoryIcon(item.category),
                size: 88,
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ),
            Positioned(
              top: 4,
              left: 4,
              child: IconButton(
                icon: const CircleAvatar(
                  backgroundColor: Colors.white,
                  radius: 18,
                  child: Icon(Icons.arrow_back, color: AppColors.ink, size: 20),
                ),
                tooltip: l10n.a11yBack,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 16,
              child: Text(
                item.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                  letterSpacing: -0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddOnTile extends StatelessWidget {
  const _AddOnTile({
    required this.addOn,
    required this.selected,
    required this.onChanged,
  });

  final CartAddOn addOn;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        toggled: selected,
        excludeSemantics: true,
        label: '${addOn.name}, +${formatMyr(addOn.price)}',
        child: Material(
          color: selected ? AppColors.amberPale : Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onChanged(!selected),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? AppColors.amberDark : AppColors.outline,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle : Icons.add_circle_outline,
                    color: selected ? AppColors.amberDark : AppColors.inkSoft,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(addOn.name)),
                  Text(
                    '+${formatMyr(addOn.price)}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final VoidCallback? onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.amberPale,
        borderRadius: BorderRadius.circular(30),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onDecrement,
            icon: const Icon(Icons.remove_circle),
            color: AppColors.roast,
            tooltip: l10n.a11yDecreaseQuantity,
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            onPressed: onIncrement,
            icon: const Icon(Icons.add_circle),
            color: AppColors.roast,
            tooltip: l10n.a11yIncreaseQuantity,
          ),
        ],
      ),
    );
  }
}
