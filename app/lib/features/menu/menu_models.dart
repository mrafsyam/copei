/// One flavour choice for a drink, e.g. "Hazelnut" for a Latte. A flavour
/// replaces the drink's base price (it doesn't add to it), matching how
/// the menu board lists them: Latte RM10, Hazelnut Latte RM11.
class Flavour {
  const Flavour({required this.name, this.priceIced, this.priceHot});

  final String name;
  final double? priceIced;
  final double? priceHot;

  double? priceFor(String variant) => variant == 'iced' ? priceIced : priceHot;
}

class MenuItem {
  const MenuItem({
    required this.itemId,
    required this.category,
    required this.name,
    required this.description,
    this.priceIced,
    this.priceHot,
    this.badge,
    this.flavours = const [],
    this.allowsAddOns = true,
  });

  final String itemId;
  final String category;
  final String name;
  final String description;
  final double? priceIced;
  final double? priceHot;
  final String? badge;

  /// Optional flavours. When non-empty, the item page shows a picker with
  /// "Original" (the base price) first, then these.
  final List<Flavour> flavours;

  /// Whether Extra Shot / Syrup can be added (not offered on teas/sodas).
  final bool allowsAddOns;

  double? priceFor(String variant, {Flavour? flavour}) =>
      flavour != null ? flavour.priceFor(variant) : (variant == 'iced' ? priceIced : priceHot);

  /// Whether [variant] ('iced'/'hot') is available, for the base drink or
  /// the given flavour.
  bool hasVariant(String variant, {Flavour? flavour}) =>
      priceFor(variant, flavour: flavour) != null;

  /// What [flavour] adds to the Original drink's price, e.g. +RM1 for a
  /// Hazelnut Latte. Measured at a temperature both are sold at, so it
  /// stays the same whichever temperature is picked.
  double flavourExtra(Flavour flavour, String variant) {
    for (final v in [variant, 'iced', 'hot']) {
      final base = priceFor(v);
      final withFlavour = flavour.priceFor(v);
      if (base != null && withFlavour != null) return withFlavour - base;
    }
    return 0;
  }

  /// The cheapest price across temperatures and flavours, for the menu
  /// card's "from RM x" label.
  double? get startingPrice {
    final prices = [
      priceIced,
      priceHot,
      for (final f in flavours) ...[f.priceIced, f.priceHot],
    ].whereType<double>().toList()..sort();
    return prices.isEmpty ? null : prices.first;
  }

  /// True when the item has more than one possible price (so the menu card
  /// should say "from").
  bool get hasPriceRange {
    final prices = {
      priceIced,
      priceHot,
      for (final f in flavours) ...[f.priceIced, f.priceHot],
    }.whereType<double>();
    return prices.length > 1;
  }
}
