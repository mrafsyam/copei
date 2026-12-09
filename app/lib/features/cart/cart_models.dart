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
const extraSyrupAddOn = CartAddOn(name: 'Extra syrup', price: 2);
const addOnCatalog = [extraShotAddOn, extraSyrupAddOn];

/// The name an add-on goes by for a drink with [flavour] picked. The
/// board's "Syrup" add-on is an extra pump of syrup, so with a flavour
/// picked it says which one ("Extra Hazelnut syrup"), for the customer
/// and for the barista reading the WhatsApp order.
String addOnNameFor(CartAddOn addOn, {String? flavour}) {
  if (addOn.name == extraSyrupAddOn.name && flavour != null) {
    return 'Extra $flavour syrup';
  }
  return addOn.name;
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

  final String lineId;
  final String itemId;
  final String name;
  final String variant; // 'iced' or 'hot'
  final String? flavour; // e.g. 'Hazelnut'; null for the original drink
  final double unitPrice;
  final List<CartAddOn> addOns;
  final int quantity;

  double get addOnTotal => addOns.fold(0, (sum, a) => sum + a.price);
  double get lineTotal => (unitPrice + addOnTotal) * quantity;

  factory CartLine.fromJson(Map<String, dynamic> json) => CartLine(
    lineId: json['lineId'] as String,
    itemId: json['itemId'] as String,
    name: json['name'] as String,
    variant: json['variant'] as String,
    flavour: json['flavour'] as String?,
    unitPrice: (json['unitPrice'] as num).toDouble(),
    addOns: [
      for (final a in json['addOns'] as List? ?? const [])
        CartAddOn.fromJson(a as Map<String, dynamic>),
    ],
    quantity: json['quantity'] as int,
  );

  Map<String, dynamic> toJson() => {
    'lineId': lineId,
    'itemId': itemId,
    'name': name,
    'variant': variant,
    'flavour': flavour,
    'unitPrice': unitPrice,
    'addOns': [for (final a in addOns) a.toJson()],
    'quantity': quantity,
  };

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
