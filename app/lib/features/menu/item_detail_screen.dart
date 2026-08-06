import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

    return Scaffold(
      appBar: AppBar(title: Text(item.name)),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (item.description.isNotEmpty) ...[
                  Text(item.description),
                  const SizedBox(height: 16),
                ],
                if (hasBothVariants) ...[
                  Text(
                    'Temperature',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'iced',
                        label: Text(
                          'Iced (RM${item.priceIced!.toStringAsFixed(2)})',
                        ),
                      ),
                      ButtonSegment(
                        value: 'hot',
                        label: Text(
                          'Hot (RM${item.priceHot!.toStringAsFixed(2)})',
                        ),
                      ),
                    ],
                    selected: {_variant},
                    onSelectionChanged: (selection) =>
                        setState(() => _variant = selection.first),
                  ),
                  const SizedBox(height: 16),
                ],
                Text('Add-ons', style: Theme.of(context).textTheme.titleMedium),
                for (final addOn in addOnCatalog)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _selectedAddOnNames.contains(addOn.name),
                    title: Text(
                      '${addOn.name} (+RM${addOn.price.toStringAsFixed(2)})',
                    ),
                    onChanged: (checked) => setState(() {
                      if (checked ?? false) {
                        _selectedAddOnNames.add(addOn.name);
                      } else {
                        _selectedAddOnNames.remove(addOn.name);
                      }
                    }),
                  ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Quantity',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text('$_quantity', style: Theme.of(context).textTheme.titleLarge),
                    IconButton(
                      onPressed: () => setState(() => _quantity++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton(
                onPressed: _addToCart,
                child: Text('Add to cart — RM${_totalPrice.toStringAsFixed(2)}'),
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Added to cart')));
  }
}
