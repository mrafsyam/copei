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

/// Fixed add-on catalog matching the "Latte Selections" pricing on the
/// physical menu board (Extra Shot RM3, Syrup RM2). The backend doesn't
/// validate these server-side yet — see the "Voucher/discount amounts...
/// trusted from the caller" note in backend/apps_script/README.md, which
/// applies here too.
const addOnCatalog = [
  CartAddOn(name: 'Extra Shot', price: 3),
  CartAddOn(name: 'Syrup', price: 2),
];

class CartLine {
  const CartLine({
    required this.lineId,
    required this.itemId,
    required this.name,
    required this.variant,
    required this.unitPrice,
    required this.addOns,
    required this.quantity,
  });

  final String lineId;
  final String itemId;
  final String name;
  final String variant; // 'iced' or 'hot'
  final double unitPrice;
  final List<CartAddOn> addOns;
  final int quantity;

  double get addOnTotal => addOns.fold(0, (sum, a) => sum + a.price);
  double get lineTotal => (unitPrice + addOnTotal) * quantity;

  CartLine copyWith({int? quantity}) => CartLine(
    lineId: lineId,
    itemId: itemId,
    name: name,
    variant: variant,
    unitPrice: unitPrice,
    addOns: addOns,
    quantity: quantity ?? this.quantity,
  );

  Map<String, dynamic> toOrderLineJson() => {
    'itemId': itemId,
    'variant': variant,
    'quantity': quantity,
    'addOns': addOns.map((a) => a.toJson()).toList(),
  };
}
