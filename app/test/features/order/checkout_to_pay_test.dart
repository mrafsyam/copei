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

Widget _app(ProviderContainer container, DateTime now) {
  final router = GoRouter(
    initialLocation: '/checkout',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: '/checkout',
        builder: (_, _) => CheckoutScreen(now: () => now),
      ),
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

ProviderContainer _containerWithLatte() {
  final container = ProviderContainer();
  container
      .read(cartControllerProvider.notifier)
      .addItem(
        const CartLine(
          lineId: 'l1',
          itemId: 'latte',
          name: 'Latte',
          variant: 'iced',
          unitPrice: 10,
          addOns: [CartAddOn(name: 'Extra Shot', price: 3)],
          quantity: 1,
        ),
      );
  return container;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('checkout shows add-ons, and Place order opens the Pay screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();

    expect(find.text('1x Latte (Iced)'), findsOneWidget);
    expect(find.text('+ Extra Shot'), findsOneWidget);
    // Place order is pinned at the bottom, visible without scrolling.
    expect(find.text('Place order').hitTestable(), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ali');
    await tester.enterText(find.byType(TextField).at(1), '0123456789');
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();

    expect(find.text('Send order on WhatsApp'), findsOneWidget);
    expect(find.text('RM 13.00'), findsWidgets);
    expect(container.read(cartControllerProvider), isEmpty);
    final saved = container.read(pendingOrderProvider).value!;
    expect(
      saved.whatsAppMessage,
      contains('1x Latte (Iced) + Extra Shot - RM 13.00'),
    );
    expect(saved.whatsAppMessage, contains('Name: Ali'));
  });

  testWidgets('missing name or phone shows an error and stays on checkout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(
      find.text('Please enter your name and phone number.'),
      findsOneWidget,
    );
    expect(find.text('Send order on WhatsApp'), findsNothing);
  });

  testWidgets('when closed, ASAP is off and a pickup time is required', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 12)));
    await tester.pumpAndSettle();
    expect(find.textContaining("We're closed right now"), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ali');
    await tester.enterText(find.byType(TextField).at(1), '0123456789');
    await tester.tap(find.text('Place order'));
    await tester.pumpAndSettle();
    expect(find.text('Please pick a pickup time.'), findsOneWidget);
  });

  testWidgets(
    'tapping Schedule for later opens the time picker, even when already selected',
    (tester) async {
      tester.view.physicalSize = const Size(412 * 3, 915 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final container = _containerWithLatte();
      addTearDown(container.dispose);

      // 5:40 AM: closed, so "Schedule for later" starts selected.
      await tester.pumpWidget(_app(container, DateTime(2026, 12, 5, 5, 40)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Schedule for later'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Pickup at 5:00 PM'), findsOneWidget);

      // Tapping again lets them change it.
      await tester.tap(find.text('Pickup at 5:00 PM'));
      await tester.pumpAndSettle();
      expect(find.byType(TimePickerDialog), findsOneWidget);
    },
  );
}
