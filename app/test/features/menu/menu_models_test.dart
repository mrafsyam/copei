import 'package:copei_coffee/features/menu/menu_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MenuItem.fromJson', () {
    test('parses all fields', () {
      final item = MenuItem.fromJson(const {
        'itemId': 'i1',
        'category': 'Latte',
        'name': 'Iced Latte',
        'description': 'Smooth and creamy',
        'priceIced': 9.9,
        'priceHot': 8.9,
        'badge': 'New',
      });
      expect(item.itemId, 'i1');
      expect(item.category, 'Latte');
      expect(item.name, 'Iced Latte');
      expect(item.priceIced, 9.9);
      expect(item.priceHot, 8.9);
      expect(item.badge, 'New');
    });

    test('defaults missing optional fields', () {
      final item = MenuItem.fromJson(const {'itemId': 'i1'});
      expect(item.category, '');
      expect(item.name, '');
      expect(item.description, '');
      expect(item.priceIced, isNull);
      expect(item.priceHot, isNull);
      expect(item.badge, isNull);
    });
  });

  group('MenuItem.startingPrice', () {
    test('returns the lower of iced/hot when both are set', () {
      final item = MenuItem.fromJson(const {
        'itemId': 'i1',
        'priceIced': 12.0,
        'priceHot': 9.0,
      });
      expect(item.startingPrice, 9.0);
    });

    test('returns the only price when one variant is unavailable', () {
      final item = MenuItem.fromJson(const {'itemId': 'i1', 'priceHot': 7.5});
      expect(item.startingPrice, 7.5);
    });

    test('returns null when neither price is set', () {
      final item = MenuItem.fromJson(const {'itemId': 'i1'});
      expect(item.startingPrice, isNull);
    });
  });
}
