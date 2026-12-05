import 'package:copei_coffee/features/cart/cart_models.dart';
import 'package:copei_coffee/features/cart/cart_providers.dart';
import 'package:copei_coffee/features/order/checkout_screen.dart';
import 'package:copei_coffee/features/order/pay_screen.dart';
import 'package:copei_coffee/features/order/pending_order.dart';
import 'package:copei_coffee/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(ProviderContainer container, DateTime now, {String initial = '/checkout'}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('HOME'))),
      GoRoute(path: '/checkout', builder: (_, _) => CheckoutScreen(now: () => now)),
      GoRoute(path: '/pay', builder: (_, _) => const PayScreen()),
    ],
  );
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

const _latte = CartLine(
  lineId: 'l1',
  itemId: 'latte',
  name: 'Latte',
  variant: 'iced',
  unitPrice: 10,
  addOns: [CartAddOn(name: 'Extra Shot', price: 3)],
  quantity: 1,
);

ProviderContainer _containerWithLatte() {
  final container = ProviderContainer();
  container.read(cartControllerProvider.notifier).addItem(_latte);
  return container;
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(412 * 3, 915 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> _fillDetails(WidgetTester tester, {String phone = '0123456789'}) async {
  await tester.enterText(find.byType(TextFormField).at(0), 'Ali');
  await tester.enterText(find.byType(TextFormField).at(1), phone);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('checkout shows add-ons, and Continue to payment opens the Pay screen', (
    tester,
  ) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();

    expect(find.text('1x Latte (Iced)'), findsOneWidget);
    expect(find.text('+ Extra Shot'), findsOneWidget);
    // The button is pinned at the bottom, visible without scrolling.
    expect(find.text('Continue to payment').hitTestable(), findsOneWidget);
    expect(find.text('ASAP (about 10 min)'), findsOneWidget);

    await _fillDetails(tester, phone: '+60 12-345 6789');
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();

    expect(find.text('Pay by DuitNow QR'), findsOneWidget);
    // The cart is kept until the order is sent, so it can still be edited.
    expect(container.read(cartControllerProvider), hasLength(1));
    final saved = container.read(pendingOrderProvider).value!;
    expect(saved.cartLines.single.lineId, 'l1');
    expect(saved.whatsAppMessage, contains('1x Latte (Iced) + Extra Shot - RM 13.00'));
    expect(saved.whatsAppMessage, contains('Name: Ali'));
    // The phone number is tidied into the usual local form.
    expect(saved.whatsAppMessage, contains('Phone: 012-345 6789'));
  });

  testWidgets('missing name or phone shows an error under each field', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter your phone number.'), findsOneWidget);
    expect(find.text('Pay by DuitNow QR'), findsNothing);
  });

  testWidgets('a phone number that is not a Malaysian mobile is rejected', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    await _fillDetails(tester, phone: '12345');
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a Malaysian mobile number'), findsOneWidget);
    expect(container.read(pendingOrderProvider).value, isNull);
  });

  testWidgets('when closed, ASAP is off and a time from 5 PM must be picked', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 12)));
    await tester.pumpAndSettle();
    expect(find.textContaining("We're closed right now"), findsOneWidget);
    // Only times in tonight's opening hours are offered.
    expect(find.text('5:00 PM'), findsOneWidget);
    expect(find.text('4:45 PM'), findsNothing);

    await _fillDetails(tester);
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Please pick a pickup time.'), findsOneWidget);

    await tester.tap(find.text('5:00 PM'));
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(container.read(pendingOrderProvider).value!.pickup, '5:00 PM');
  });

  group('Pay screen', () {
    PendingOrder order() => PendingOrder(
      lines: [OrderLine.fromCartLine(_latte)],
      cartLines: const [_latte],
      name: 'Ali',
      phone: '012-345 6789',
      pickup: 'ASAP',
      placedAt: DateTime.now(),
    );

    testWidgets('step 2 (send) stays locked until step 1 (pay) is done', (tester) async {
      _phoneSize(tester);
      final container = _containerWithLatte();
      addTearDown(container.dispose);
      await container.read(pendingOrderProvider.future);
      await container.read(pendingOrderProvider.notifier).save(order());

      await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20), initial: '/pay'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Pay first, then send your order here.'), 300);
      expect(find.text('Pay first, then send your order here.'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Send order on WhatsApp'), findsNothing);

      await tester.scrollUntilVisible(find.text("I've paid"), -300);
      await tester.tap(find.text("I've paid"));
      await tester.pumpAndSettle();

      expect(find.text('Paid RM 13.00'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Send order on WhatsApp'), findsOneWidget);
    });

    testWidgets('confirming it was sent clears the cart and offers a new order', (tester) async {
      _phoneSize(tester);
      final container = _containerWithLatte();
      addTearDown(container.dispose);
      await container.read(pendingOrderProvider.future);
      await container
          .read(pendingOrderProvider.notifier)
          .save(order().copyWith(paidAt: DateTime.now(), whatsAppOpened: true));

      await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20), initial: '/pay'));
      await tester.pumpAndSettle();

      expect(find.text('Did you press Send in WhatsApp?'), findsOneWidget);
      await tester.tap(find.text("Yes, it's sent"));
      await tester.pumpAndSettle();

      expect(find.text('Order sent'), findsOneWidget);
      expect(container.read(pendingOrderProvider).value!.isSent, isTrue);
      expect(container.read(cartControllerProvider), isEmpty);
      expect(find.widgetWithText(FilledButton, 'Start a new order'), findsOneWidget);
    });

    testWidgets('starting a new order before sending asks first', (tester) async {
      _phoneSize(tester);
      final container = _containerWithLatte();
      addTearDown(container.dispose);
      await container.read(pendingOrderProvider.future);
      await container.read(pendingOrderProvider.notifier).save(order());

      await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20), initial: '/pay'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Start a new order'), 300);
      await tester.tap(find.text('Start a new order'));
      await tester.pumpAndSettle();
      expect(find.text('Start a new order?'), findsOneWidget);

      await tester.tap(find.text('Keep it'));
      await tester.pumpAndSettle();
      expect(container.read(pendingOrderProvider).value, isNotNull);
    });
  });
}
