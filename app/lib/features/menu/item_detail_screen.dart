import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/copei_icons.dart';
import '../cart/cart_models.dart';
import '../cart/cart_providers.dart';
import '../cart/cart_screen.dart';
import 'menu_models.dart';

class ItemDetailScreen extends ConsumerStatefulWidget {
  const ItemDetailScreen({super.key, required this.item});

  final MenuItem item;

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  late String _variant;
  Flavour? _flavour; // null = Original
  final Set<String> _selectedAddOnNames = {};
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _variant = widget.item.priceIced != null ? 'iced' : 'hot';
  }

  double get _unitPrice => widget.item.priceFor(_variant, flavour: _flavour)!;

  void _selectFlavour(Flavour? flavour) {
    setState(() {
      _flavour = flavour;
      // Some flavours are iced-only (e.g. Spanish Latte's). Switch
      // temperature rather than leave an unavailable one selected.
      if (!widget.item.hasVariant(_variant, flavour: flavour)) {
        _variant = _variant == 'iced' ? 'hot' : 'iced';
      }
    });
  }

  List<CartAddOn> get _selectedAddOns => !widget.item.allowsAddOns
      ? const []
      : addOnCatalog
            .where((a) => _selectedAddOnNames.contains(a.name))
            .map((a) => addOnFor(a, flavour: _flavour?.name))
            .toList();

  /// Temperature buttons show the Original drink's price, with the dearer
  /// temperature as an extra ("Hot · RM 9.00", "Iced · +RM 1.00"), so the
  /// labels don't change when a flavour is picked.
  String _variantLabel(String variant) {
    final item = widget.item;
    final hot = item.priceHot;
    final iced = item.priceIced;
    final price = item.priceFor(variant);
    if (hot == null || iced == null || price == null) {
      return formatMyr(price ?? 0);
    }
    final cheaper = hot <= iced ? 'hot' : 'iced';
    if (variant == cheaper) return formatMyr(price);
    return '+${formatMyr(price - item.priceFor(cheaper)!)}';
  }

  double get _totalPrice =>
      (_unitPrice + _selectedAddOns.fold(0.0, (s, a) => s + a.price)) *
      _quantity;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final l10n = AppLocalizations.of(context)!;
    final hasBothVariants =
        item.hasVariant('iced', flavour: _flavour) && item.hasVariant('hot', flavour: _flavour);
    final onlyVariantLabel = item.hasVariant('iced', flavour: _flavour)
        ? l10n.itemOnlyIced
        : l10n.itemOnlyHot;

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
                if (!hasBothVariants) ...[
                  Text(
                    onlyVariantLabel,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.inkSoft,
                    ),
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
                        label: Text(l10n.itemVariantIced(_variantLabel('iced'))),
                      ),
                      ButtonSegment(
                        value: 'hot',
                        icon: const Icon(Icons.local_fire_department, size: 16),
                        label: Text(l10n.itemVariantHot(_variantLabel('hot'))),
                      ),
                    ],
                    selected: {_variant},
                    onSelectionChanged: (selection) =>
                        setState(() => _variant = selection.first),
                  ),
                  const SizedBox(height: 24),
                ],
                if (item.flavours.isNotEmpty) ...[
                  Text(l10n.itemFlavour, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Original has no price; flavours show what they add.
                      _FlavourChip(
                        label: l10n.itemFlavourOriginal,
                        extra: 0,
                        selected: _flavour == null,
                        onTap: () => _selectFlavour(null),
                      ),
                      for (final flavour in item.flavours)
                        _FlavourChip(
                          label: flavour.name,
                          extra: item.flavourExtra(flavour, _variant),
                          selected: _flavour == flavour,
                          onTap: () => _selectFlavour(flavour),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                if (item.allowsAddOns) ...[
                Text(l10n.itemAddOns, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                for (final addOn in addOnCatalog) _AddOnTile(
                  addOn: addOnFor(addOn, flavour: _flavour?.name),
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
                ],
              ],
            ),
          ),
          // Quantity and Add to cart together, always on screen.
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.outline)),
              ),
              child: Row(
                children: [
                  _QuantityStepper(
                    quantity: _quantity,
                    onDecrement: _quantity > 1 ? () => setState(() => _quantity--) : null,
                    onIncrement: () => setState(() => _quantity++),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _addToCart,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(l10n.itemAddToCart(formatMyr(_totalPrice))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addToCart() {
    final line = CartLine(
        lineId: DateTime.now().microsecondsSinceEpoch.toString(),
        itemId: widget.item.itemId,
        name: widget.item.name,
        variant: _variant,
        flavour: _flavour?.name,
        unitPrice: _unitPrice,
        addOns: _selectedAddOns,
        quantity: _quantity,
    );
    ref.read(cartControllerProvider.notifier).addItem(line);
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    navigator.pop();
    // Say exactly what went in, with a shortcut to the cart.
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.itemAddedSnackbar(
          _quantity > 1 ? '${_quantity}x ${line.title}' : line.title,
        )),
        action: SnackBarAction(
          label: l10n.cartView,
          textColor: AppColors.amber,
          onPressed: () => navigator.push(
            MaterialPageRoute<void>(builder: (_) => const CartScreen()),
          ),
        ),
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
        // excludeSemantics drops the InkWell's own tap action, so give
        // screen readers (and browser accessibility clicks) one here.
        onTap: () => onChanged(!selected),
        label: '${addOn.name}, +${formatMyr(addOn.price)}',
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onChanged(!selected),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                // Same "selected" look as chips and the temperature
                // buttons: ink.
                border: Border.all(
                  color: selected ? AppColors.ink : AppColors.outline,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle : Icons.add_circle_outline,
                    color: selected ? AppColors.ink : AppColors.inkSoft,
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

class _FlavourChip extends StatelessWidget {
  const _FlavourChip({
    required this.label,
    required this.extra,
    required this.selected,
    required this.onTap,
  });

  final String label;

  /// What this flavour adds to the price; 0 shows no price.
  final double extra;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(extra == 0 ? label : '$label · +${formatMyr(extra)}'),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}
