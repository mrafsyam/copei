import 'package:copei_coffee/features/menu/menu_data.dart';
import 'package:copei_coffee/features/menu/menu_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const latte = MenuItem(
    itemId: 'latte',
    category: 'Latte',
    name: 'Latte',
    description: '',
    priceIced: 10,
    priceHot: 9,
    flavours: [
      Flavour(name: 'Hazelnut', priceIced: 11, priceHot: 10),
      Flavour(name: 'Akasia Honey', priceIced: 12, priceHot: 11),
    ],
  );

  test('priceFor uses the flavour price when a flavour is picked', () {
    expect(latte.priceFor('iced'), 10);
    expect(latte.priceFor('hot'), 9);
    expect(latte.priceFor('iced', flavour: latte.flavours[1]), 12);
  });

  test('startingPrice is the cheapest across temperatures and flavours', () {
    expect(latte.startingPrice, 9);
    expect(latte.hasPriceRange, isTrue);
  });

  test('a single-price item has no price range', () {
    const tea = MenuItem(
      itemId: 't',
      category: 'Tea & Soda',
      name: 'Tea',
      description: '',
      priceIced: 7,
    );
    expect(tea.hasPriceRange, isFalse);
    expect(tea.hasVariant('hot'), isFalse);
  });

  group('bundled menu', () {
    test('matches the menu board: 23 drinks in 6 categories', () {
      expect(copeiMenu, hasLength(23));
      expect(copeiMenu.map((i) => i.category).toSet(), hasLength(6));
    });

    test('has the flavour lists from the board', () {
      int flavours(String id) => copeiMenu.firstWhere((i) => i.itemId == id).flavours.length;
      expect(flavours('latte'), 7);
      expect(flavours('matcha-latte'), 4);
      expect(flavours('chocolate'), 3);
      expect(flavours('white-coffee'), 4);
      expect(flavours('spanish-latte'), 4);
    });

    test('teas and sodas take no add-ons; other drinks do', () {
      for (final item in copeiMenu) {
        expect(item.allowsAddOns, item.category != 'Tea & Soda', reason: item.name);
      }
    });

    test('every item and flavour has at least one price', () {
      for (final item in copeiMenu) {
        expect(item.startingPrice, isNotNull, reason: item.name);
        for (final f in item.flavours) {
          expect(f.priceIced ?? f.priceHot, isNotNull, reason: '${item.name} ${f.name}');
        }
      }
    });
  });
}
