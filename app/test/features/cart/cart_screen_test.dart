import 'package:copei_coffee/features/cart/cart_models.dart';
import 'package:copei_coffee/features/cart/cart_providers.dart';
import 'package:copei_coffee/features/cart/cart_screen.dart';
import 'package:copei_coffee/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _localizedApp = MaterialApp(
  localizationsDelegates: [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: CartScreen(),
);

void main() {
  testWidgets('shows an empty-cart message when there are no lines', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: _localizedApp));
    expect(find.text('Your cart is empty.'), findsOneWidget);
    expect(find.text('Checkout'), findsNothing);
  });

  testWidgets('shows cart lines, subtotal, and a checkout button when items are present', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(cartControllerProvider.notifier).addItem(
          const CartLine(
            lineId: 'l1',
            itemId: 'i1',
            name: 'Iced Latte',
            variant: 'iced',
            unitPrice: 9.9,
            addOns: [],
            quantity: 2,
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: _localizedApp),
    );

    expect(find.text('Iced Latte (iced)'), findsOneWidget);
    expect(find.textContaining('19.80'), findsWidgets);
    expect(find.text('Checkout'), findsOneWidget);
  });

  testWidgets('tapping + and - updates the quantity', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(cartControllerProvider.notifier).addItem(
          const CartLine(
            lineId: 'l1',
            itemId: 'i1',
            name: 'Iced Latte',
            variant: 'iced',
            unitPrice: 10,
            addOns: [],
            quantity: 1,
          ),
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: _localizedApp),
    );

    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pump();
    expect(container.read(cartControllerProvider).single.quantity, 2);

    await tester.tap(find.byIcon(Icons.remove_circle_outline));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.remove_circle_outline));
    await tester.pump();
    // Quantity dropped to 0 -> the line is removed entirely.
    expect(container.read(cartControllerProvider), isEmpty);
  });
}
