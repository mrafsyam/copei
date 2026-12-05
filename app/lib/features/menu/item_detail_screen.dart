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

/// A drink's page: temperature, flavour, add-ons and quantity, with the
/// live total on the button. Pass [editing] to change a line already in
/// the cart; the page then opens with that line's choices.
class ItemDetailScreen extends ConsumerStatefulWidget {
  const ItemDetailScreen({super.key, required this.item, this.editing});

  final MenuItem item;
  final CartLine? editing;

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
    final item = widget.item;
    final editing = widget.editing;
    if (editing == null) {
      _variant = item.priceIced != null ? 'iced' : 'hot';
      return;
    }
    _flavour = item.flavours.where((f) => f.name == editing.flavour).firstOrNull;
    _variant = item.hasVariant(editing.variant, flavour: _flavour)
        ? editing.variant
        : (item.priceIced != null ? 'iced' : 'hot');
    _quantity = editing.quantity;
    for (final addOn in addOnCatalog) {
      final stored = addOnNameFor(addOn, flavour: editing.flavour);
      if (editing.addOns.any((a) => a.name == stored || a.name == addOn.name)) {
        _selectedAddOnNames.add(addOn.name);
      }
    }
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

  /// The selected add-ons as they go in the cart, named for the chosen
  /// flavour ("Extra Hazelnut syrup").
  List<CartAddOn> get _selectedAddOns => !widget.item.allowsAddOns
      ? const []
      : [
          for (final a in addOnCatalog)
            if (_selectedAddOnNames.contains(a.name))
              CartAddOn(name: addOnNameFor(a, flavour: _flavour?.name), price: a.price),
        ];

  double get _totalPrice =>
      (_unitPrice + _selectedAddOns.fold(0.0, (s, a) => s + a.price)) * _quantity;

  /// How much more [variant] costs than the cheaper temperature, for the
  /// current flavour. Zero for the cheaper one.
  double _variantExtra(String variant) {
    final item = widget.item;
    final prices = [
      item.priceFor('iced', flavour: _flavour),
      item.priceFor('hot', flavour: _flavour),
    ].whereType<double>();
    final mine = item.priceFor(variant, flavour: _flavour);
    if (mine == null || prices.isEmpty) return 0;
    return mine - prices.reduce((a, b) => a < b ? a : b);
  }

  /// How much more [flavour] costs than Original, at the temperature it
  /// would be served in. Stays the same when only the temperature
  /// changes, so the chips don't jump around.
  double _flavourExtra(Flavour flavour) {
    final item = widget.item;
    final variant = flavour.priceFor(_variant) != null
        ? _variant
        : (_variant == 'iced' ? 'hot' : 'iced');
    final price = flavour.priceFor(variant);
    final base = item.priceFor(variant) ?? item.startingPrice;
    if (price == null || base == null) return 0;
    return price - base;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hasBothVariants =
        item.hasVariant('iced', flavour: _flavour) && item.hasVariant('hot', flavour: _flavour);
    final onlyVariantLabel = item.hasVariant('iced', flavour: _flavour)
        ? l10n.itemOnlyIced
        : l10n.itemOnlyHot;

    String withExtra(String label, double extra) =>
        extra > 0 ? '$label · ${l10n.itemPriceExtra(formatMyr(extra))}' : label;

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
                    style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 20),
                ],
                if (!hasBothVariants) ...[
                  Text(
                    onlyVariantLabel,
                    style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                  ),
                  const SizedBox(height: 20),
                ],
                if (hasBothVariants) ...[
                  Text(l10n.itemTemperature, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      segments: [
                        ButtonSegment(
                          value: 'iced',
                          icon: const Icon(Icons.ac_unit, size: 16),
                          label: Text(withExtra(l10n.itemVariantIced, _variantExtra('iced'))),
                        ),
                        ButtonSegment(
                          value: 'hot',
                          icon: const Icon(Icons.local_fire_department, size: 16),
                          label: Text(withExtra(l10n.itemVariantHot, _variantExtra('hot'))),
                        ),
                      ],
                      selected: {_variant},
                      onSelectionChanged: (selection) =>
                          setState(() => _variant = selection.first),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                if (item.flavours.isNotEmpty) ...[
                  Text(l10n.itemFlavour, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(l10n.itemFlavourOriginal),
                        selected: _flavour == null,
                        onSelected: (_) => _selectFlavour(null),
                      ),
                      for (final flavour in item.flavours)
                        ChoiceChip(
                          label: Text(withExtra(flavour.name, _flavourExtra(flavour))),
                          selected: _flavour == flavour,
                          onSelected: (_) => _selectFlavour(flavour),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
                if (item.allowsAddOns) ...[
                  Text(l10n.itemAddOns, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  for (final addOn in addOnCatalog)
                    _AddOnTile(
                      name: addOnNameFor(addOn, flavour: _flavour?.name),
                      hint: addOn == extraSyrupAddOn && _flavour == null
                          ? l10n.itemSyrupHint
                          : null,
                      price: addOn.price,
                      selected: _selectedAddOnNames.contains(addOn.name),
                      onChanged: (checked) => setState(() {
                        if (checked) {
                          _selectedAddOnNames.add(addOn.name);
                        } else {
                          _selectedAddOnNames.remove(addOn.name);
                        }
                      }),
                    ),
                ],
              ],
            ),
          ),
          // Quantity sits with the button, so it's in view before adding.
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.outline)),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                          child: Text(
                            widget.editing == null
                                ? l10n.itemAddToCart(formatMyr(_totalPrice))
                                : l10n.itemUpdateCart(formatMyr(_totalPrice)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _addToCart() {
    final editing = widget.editing;
    final line = CartLine(
      lineId: editing?.lineId ?? DateTime.now().microsecondsSinceEpoch.toString(),
      itemId: widget.item.itemId,
      name: widget.item.name,
      variant: _variant,
      flavour: _flavour?.name,
      unitPrice: _unitPrice,
      addOns: _selectedAddOns,
      quantity: _quantity,
    );
    final cart = ref.read(cartControllerProvider.notifier);
    final navigator = Navigator.of(context);
    if (editing != null) {
      cart.replaceLine(editing.lineId, line);
      navigator.pop();
      return;
    }
    cart.addItem(line);
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.itemAddedSnackbar(line.title)),
          // With an action, Flutter keeps a snackbar up until dismissed;
          // this one should go after its usual few seconds.
          persist: false,
          action: SnackBarAction(
            label: l10n.itemViewCart,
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

/// An add-on row, drawn in the app's one selected style (amber fill, ink
/// border, ink check) so it reads the same as the chips above it.
class _AddOnTile extends StatelessWidget {
  const _AddOnTile({
    required this.name,
    required this.price,
    required this.selected,
    required this.onChanged,
    this.hint,
  });

  final String name;
  final String? hint;
  final double price;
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
        label: '$name, +${formatMyr(price)}',
        child: Material(
          color: selected ? AppColors.amber : Colors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onChanged(!selected),
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: selected
                    ? Border.all(color: AppColors.ink, width: 1.5)
                    : Border.all(color: AppColors.outline),
              ),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.check_circle : Icons.add_circle_outline,
                    color: AppColors.ink,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(color: AppColors.ink)),
                        if (hint != null)
                          Text(
                            hint!,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.inkSoft,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    '+${formatMyr(price)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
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
    return Semantics(
      label: l10n.itemQuantity,
      value: '$quantity',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.amberPale,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onDecrement,
              icon: const Icon(Icons.remove),
              color: AppColors.roast,
              tooltip: l10n.a11yDecreaseQuantity,
            ),
            SizedBox(
              width: 22,
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: onIncrement,
              icon: const Icon(Icons.add),
              color: AppColors.roast,
              tooltip: l10n.a11yIncreaseQuantity,
            ),
          ],
        ),
      ),
    );
  }
}
