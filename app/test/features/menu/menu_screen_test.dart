import 'package:copei_coffee/features/menu/menu_screen.dart';
import 'package:copei_coffee/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _localizedMenu = MaterialApp(
  localizationsDelegates: [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: MenuScreen()),
);

void main() {
  testWidgets('shows the bundled menu straight away, with no demo banner', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: _localizedMenu));
    await tester.pump();
    expect(find.text('Latte'), findsWidgets);
    expect(find.textContaining('sample', findRichText: true), findsNothing);
  });

  testWidgets('a drink with several prices says "from" its cheapest price', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: _localizedMenu));
    await tester.pump();
    // Latte: Hot RM9 up to Akasia Honey RM12.
    expect(find.text('from RM 9.00'), findsWidgets);
  });

  testWidgets('tapping a drink opens its page with the flavour picker', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: _localizedMenu));
    await tester.pump();
    await tester.tap(find.text('Coffee & milk'));
    await tester.pumpAndSettle();
    expect(find.text('Flavour'), findsOneWidget);
    // Temperature shows the Original price, with the dearer one as an
    // extra; flavours show only what they add.
    expect(find.text('Hot · RM 9.00'), findsOneWidget);
    expect(find.text('Iced · +RM 1.00'), findsOneWidget);
    expect(find.text('Original'), findsOneWidget);
    expect(find.text('Hazelnut · +RM 1.00'), findsOneWidget);
    expect(find.text('Akasia Honey · +RM 2.00'), findsOneWidget);
    await tester.ensureVisible(find.text('Hazelnut · +RM 1.00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hazelnut · +RM 1.00'));
    await tester.pumpAndSettle();
    expect(find.text('Add to cart — RM 11.00'), findsOneWidget);
    // Labels stay the same whichever temperature is picked.
    await tester.dragUntilVisible(
      find.text('Hot · RM 9.00'),
      find.byType(ListView),
      const Offset(0, 100),
    );
    await tester.tap(find.text('Hot · RM 9.00'));
    await tester.pumpAndSettle();
    expect(find.text('Hazelnut · +RM 1.00'), findsOneWidget);
    expect(find.text('Add to cart — RM 10.00'), findsOneWidget);
    // The syrup add-on names the chosen flavour.
    await tester.dragUntilVisible(
      find.text('Extra pump of Hazelnut'),
      find.byType(ListView),
      const Offset(0, -100),
    );
    expect(find.text('Extra pump of Hazelnut'), findsOneWidget);
  });

  testWidgets('quantity sits next to Add to cart, and adding says what went in', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: _localizedMenu));
    await tester.pump();
    await tester.tap(find.text('Coffee & milk'));
    await tester.pumpAndSettle();

    // On screen without scrolling.
    expect(find.byTooltip('Increase quantity').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pumpAndSettle();
    expect(find.text('Add to cart — RM 20.00'), findsOneWidget);

    await tester.tap(find.text('Add to cart — RM 20.00'));
    await tester.pumpAndSettle();
    expect(find.text('Added 2x Latte (Iced)'), findsOneWidget);
    expect(find.text('View cart'), findsOneWidget);
  });

  testWidgets('the category chips stay pinned while the header scrolls away', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 915 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        localizationsDelegates: _localizedMenu.localizationsDelegates,
        supportedLocales: _localizedMenu.supportedLocales,
        home: const Scaffold(
          body: MenuScreen(header: [SizedBox(height: 200, child: Text('HEADER'))]),
        ),
      ),
    ));
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('HEADER').hitTestable(), findsNothing);
    expect(find.text('All').hitTestable(), findsOneWidget);
  });
}
