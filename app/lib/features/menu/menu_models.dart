class MenuItem {
  const MenuItem({
    required this.itemId,
    required this.category,
    required this.name,
    required this.description,
    this.priceIced,
    this.priceHot,
    this.badge,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      itemId: json['itemId'] as String,
      category: json['category'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      priceIced: (json['priceIced'] as num?)?.toDouble(),
      priceHot: (json['priceHot'] as num?)?.toDouble(),
      badge: json['badge'] as String?,
    );
  }

  final String itemId;
  final String category;
  final String name;
  final String description;
  final double? priceIced;
  final double? priceHot;
  final String? badge;

  Map<String, dynamic> toJson() => {
    'itemId': itemId,
    'category': category,
    'name': name,
    'description': description,
    'priceIced': priceIced,
    'priceHot': priceHot,
    'badge': badge,
  };

  double? get startingPrice {
    final prices = [
      priceIced,
      priceHot,
    ].whereType<double>().toList()..sort();
    return prices.isEmpty ? null : prices.first;
  }
}
