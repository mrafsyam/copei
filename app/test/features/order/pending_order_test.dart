import 'package:copei_coffee/features/cart/cart_models.dart';
import 'package:copei_coffee/features/order/pending_order.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

PendingOrder _order({DateTime? placedAt}) => PendingOrder(
  lines: [
    OrderLine.fromCartLine(
      const CartLine(
        lineId: '1',
        itemId: 'latte',
        name: 'Latte',
        variant: 'iced',
        flavour: 'Hazelnut',
        unitPrice: 11,
        addOns: [CartAddOn(name: 'Extra Shot', price: 3)],
        quantity: 2,
      ),
    ),
    OrderLine.fromCartLine(
      const CartLine(
        lineId: '2',
        itemId: 'iced-peach-tea',
        name: 'Iced Peach Tea',
        variant: 'iced',
        unitPrice: 7,
        addOns: [],
        quantity: 1,
      ),
    ),
  ],
  name: 'Ali',
  phone: '012-3456789',
  pickup: 'ASAP',
  placedAt: placedAt ?? DateTime.now(),
);

void main() {
  test('total includes add-ons and quantities', () {
    expect(_order().total, 35); // (11 + 3) x 2 + 7
  });

  test('WhatsApp message lists every item with flavour and add-ons', () {
    expect(_order().whatsAppMessage, '''
Hi Copei! New order:

2x Latte (Iced, Hazelnut) + Extra Shot - RM 28.00
1x Iced Peach Tea (Iced) - RM 7.00

Total: RM 35.00
Name: Ali
Phone: 012-3456789
Pickup: ASAP

Payment receipt: attached / will send after paying''');
  });

  test('WhatsApp link goes to Copei with the message encoded', () {
    final uri = _order().whatsAppUri;
    expect(uri.host, 'wa.me');
    expect(uri.path, '/601160805779');
    expect(uri.queryParameters['text'], _order().whatsAppMessage);
  });

  group('saved on the phone', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('survives a restart (e.g. browser reload)', () async {
      final first = ProviderContainer();
      await first.read(pendingOrderProvider.future);
      await first.read(pendingOrderProvider.notifier).save(_order());
      first.dispose();

      final second = ProviderContainer();
      addTearDown(second.dispose);
      final restored = await second.read(pendingOrderProvider.future);
      expect(restored, isNotNull);
      expect(restored!.whatsAppMessage, _order().whatsAppMessage);
    });

    test('is dropped after 12 hours', () async {
      final first = ProviderContainer();
      await first.read(pendingOrderProvider.future);
      await first
          .read(pendingOrderProvider.notifier)
          .save(
            _order(
              placedAt: DateTime.now().subtract(const Duration(hours: 13)),
            ),
          );
      first.dispose();

      final second = ProviderContainer();
      addTearDown(second.dispose);
      expect(await second.read(pendingOrderProvider.future), isNull);
    });

    test('clear removes it', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      await c.read(pendingOrderProvider.future);
      await c.read(pendingOrderProvider.notifier).save(_order());
      await c.read(pendingOrderProvider.notifier).clear();
      expect(c.read(pendingOrderProvider).value, isNull);
    });
  });
}
