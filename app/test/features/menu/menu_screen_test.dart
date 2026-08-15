import 'dart:async';
import 'dart:convert';

import 'package:copei_coffee/core/api_client.dart';
import 'package:copei_coffee/features/auth/auth_providers.dart';
import 'package:copei_coffee/features/menu/menu_screen.dart';
import 'package:copei_coffee/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows a loading spinner while the menu is being fetched', (tester) async {
    // A Completer we control, rather than Future.delayed — lets the test
    // check the loading frame, then resolve it before teardown so
    // ApiClient's internal `.timeout()` Timer is cancelled cleanly instead
    // of being left pending (flutter_test fails a test that ends with any
    // Timer still pending).
    final responseCompleter = Completer<http.Response>();
    final client = MockClient((request) => responseCompleter.future);
    await tester.pumpWidget(
      ProviderScope(
        // Matches main.dart's real ProviderScope: without this, a
        // deliberately-failing fetch (the error/no-cache case below)
        // triggers Riverpod 3's default silent retry-with-backoff, whose
        // Timer can outlive the test and fire during a later one.
        retry: (retryCount, error) => null,
        overrides: [apiClientProvider.overrideWithValue(ApiClient(client: client))],
        child: _localizedMenu,
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    responseCompleter.complete(http.Response(jsonEncode({'ok': true, 'data': []}), 200));
    await tester.pumpAndSettle();
  });

  testWidgets('shows menu items grouped by category once loaded', (tester) async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'ok': true,
          'data': [
            {
              'itemId': 'i1',
              'category': 'Latte',
              'name': 'Iced Latte',
              'description': '',
              'priceIced': 9.9,
            },
            {
              'itemId': 'i2',
              'category': 'Tea',
              'name': 'Milk Tea',
              'description': '',
              'priceIced': 7.9,
            },
          ],
        }),
        200,
      );
    });
    await tester.pumpWidget(
      ProviderScope(
        // Matches main.dart's real ProviderScope: without this, a
        // deliberately-failing fetch (the error/no-cache case below)
        // triggers Riverpod 3's default silent retry-with-backoff, whose
        // Timer can outlive the test and fire during a later one.
        retry: (retryCount, error) => null,
        overrides: [apiClientProvider.overrideWithValue(ApiClient(client: client))],
        child: _localizedMenu,
      ),
    );
    await tester.pumpAndSettle();

    // "Latte"/"Tea" each appear twice now: once as a category filter chip,
    // once as the section header above that category's items.
    expect(find.text('Latte'), findsNWidgets(2));
    expect(find.text('Tea'), findsNWidgets(2));
    expect(find.text('Iced Latte'), findsOneWidget);
    expect(find.text('Milk Tea'), findsOneWidget);
  });

  testWidgets('shows an empty-menu message when the backend returns no items', (tester) async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'ok': true, 'data': []}), 200);
    });
    await tester.pumpWidget(
      ProviderScope(
        // Matches main.dart's real ProviderScope: without this, a
        // deliberately-failing fetch (the error/no-cache case below)
        // triggers Riverpod 3's default silent retry-with-backoff, whose
        // Timer can outlive the test and fire during a later one.
        retry: (retryCount, error) => null,
        overrides: [apiClientProvider.overrideWithValue(ApiClient(client: client))],
        child: _localizedMenu,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No items on the menu yet'), findsOneWidget);
  });

  testWidgets(
    'falls back to the bundled sample menu (with a banner) when the fetch fails and nothing is cached',
    (tester) async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'ok': false, 'error': 'Backend unreachable'}), 200);
      });
      await tester.pumpWidget(
        ProviderScope(
          // Matches main.dart's real ProviderScope: without this, a
          // deliberately-failing fetch triggers Riverpod 3's default
          // silent retry-with-backoff, whose Timer can outlive the test
          // and fire during a later one.
          retry: (retryCount, error) => null,
          overrides: [apiClientProvider.overrideWithValue(ApiClient(client: client))],
          child: _localizedMenu,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Showing a sample menu'), findsOneWidget);
      // A real item from the bundled sample menu (see dummy_menu.dart).
      expect(find.text('Latte'), findsWidgets);
    },
  );

  testWidgets('falls back to a cached menu with a banner when the fetch fails', (tester) async {
    SharedPreferences.setMockInitialValues({
      'menu_cache_items_v1': jsonEncode([
        {
          'itemId': 'i1',
          'category': 'Latte',
          'name': 'Iced Latte',
          'description': '',
          'priceIced': 9.9,
        },
      ]),
      'menu_cache_fetched_at_v1': DateTime(2026, 1, 1, 9).toIso8601String(),
    });
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'ok': false, 'error': 'Backend unreachable'}), 200);
    });
    await tester.pumpWidget(
      ProviderScope(
        // Matches main.dart's real ProviderScope: without this, a
        // deliberately-failing fetch (the error/no-cache case below)
        // triggers Riverpod 3's default silent retry-with-backoff, whose
        // Timer can outlive the test and fire during a later one.
        retry: (retryCount, error) => null,
        overrides: [apiClientProvider.overrideWithValue(ApiClient(client: client))],
        child: _localizedMenu,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Iced Latte'), findsOneWidget);
    expect(find.textContaining("Couldn't reach the server"), findsOneWidget);
  });
}
