class CartAddOn {
  const CartAddOn({required this.name, required this.price});

  factory CartAddOn.fromJson(Map<String, dynamic> json) => CartAddOn(
    name: json['name'] as String? ?? '',
    price: (json['price'] as num?)?.toDouble() ?? 0,
  );

  final String name;
  final double price;

  Map<String, dynamic> toJson() => {'name': name, 'price': price};
}

/// Fixed add-on catalog from the physical menu board (Extra Shot RM3,
/// Syrup RM2). Offered on every drink except teas and sodas (see
/// [MenuItem.allowsAddOns]).
const extraShotAddOn = CartAddOn(name: 'Extra Shot', price: 3);
const extraSyrupAddOn = CartAddOn(name: 'Extra syrup pump', price: 2);
const addOnCatalog = [extraShotAddOn, extraSyrupAddOn];

/// The board just says "Syrup", which is unclear next to the flavour
/// picker. With a flavour chosen it's an extra pump of that flavour.
CartAddOn addOnFor(CartAddOn addOn, {String? flavour}) {
  if (addOn.name != extraSyrupAddOn.name || flavour == null) return addOn;
  return CartAddOn(name: 'Extra pump of $flavour', price: addOn.price);
}

class CartLine {
  const CartLine({
    required this.lineId,
    required this.itemId,
    required this.name,
    required this.variant,
    this.flavour,
    required this.unitPrice,
    required this.addOns,
    required this.quantity,
  });

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    lineId: json['lineId'] as String,
    itemId: json['itemId'] as String,
    name: json['name'] as String,
    variant: json['variant'] as String,
    flavour: json['flavour'] as String?,
    unitPrice: (json['unitPrice'] as num).toDouble(),
    addOns: (json['addOns'] as List)
        .map((e) => CartAddOn.fromJson(e as Map<String, dynamic>))
        .toList(),
    quantity: json['quantity'] as int,
  );

  final String lineId;
  final String itemId;
  final String name;
  final String variant; // 'iced' or 'hot'
  final String? flavour; // e.g. 'Hazelnut'; null for the original drink
  final double unitPrice;
  final List<CartAddOn> addOns;
  final int quantity;

  Map<String, dynamic> toJson() => {
    'lineId': lineId,
    'itemId': itemId,
    'name': name,
    'variant': variant,
    'flavour': flavour,
    'unitPrice': unitPrice,
    'addOns': addOns.map((a) => a.toJson()).toList(),
    'quantity': quantity,
  };

  double get addOnTotal => addOns.fold(0, (sum, a) => sum + a.price);
  double get lineTotal => (unitPrice + addOnTotal) * quantity;

  CartLine copyWith({int? quantity}) => CartLine(
    lineId: lineId,
    itemId: itemId,
    name: name,
    variant: variant,
    flavour: flavour,
    unitPrice: unitPrice,
    addOns: addOns,
    quantity: quantity ?? this.quantity,
  );

  /// "Latte (Iced, Hazelnut)": the drink with its temperature and
  /// flavour, used in the cart, at checkout and in the WhatsApp message.
  String get title {
    final temp = variant == 'iced' ? 'Iced' : 'Hot';
    return flavour == null ? '$name ($temp)' : '$name ($temp, $flavour)';
  }

  /// "+ Extra Shot, Syrup", or null when there are no add-ons.
  String? get addOnLabel =>
      addOns.isEmpty ? null : '+ ${addOns.map((a) => a.name).join(', ')}';
}
