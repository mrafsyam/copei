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
    await tester.tap(find.text('Latte').last);
    await tester.pumpAndSettle();
    expect(find.text('Flavour'), findsOneWidget);
    expect(find.text('Hazelnut · +RM 1.00'), findsOneWidget);
    await tester.ensureVisible(find.text('Hazelnut · +RM 1.00'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hazelnut · +RM 1.00'));
    await tester.pumpAndSettle();
    expect(find.text('Add to cart — RM 11.00'), findsOneWidget);
  });
}
