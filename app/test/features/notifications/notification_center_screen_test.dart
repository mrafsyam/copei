import 'package:copei_coffee/features/auth/auth_providers.dart';
import 'package:copei_coffee/features/notifications/dummy_notifications.dart';
import 'package:copei_coffee/features/notifications/notification_center_screen.dart';
import 'package:copei_coffee/l10n/gen/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('signed-out visitor sees sample notifications, clearly labeled as demo', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // No real Firebase in a widget test — override the auth stream
          // directly rather than going through FirebaseAuth.
          authStateChangesProvider.overrideWith((ref) => Stream.value(null)),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: NotificationCenterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Showing sample notifications (demo data)'), findsOneWidget);
    expect(
      find.textContaining('Sign in to see your real notifications'),
      findsOneWidget,
    );
    // Every dummy notification's title should be visible.
    for (final item in buildDummyNotifications()) {
      expect(find.text(item.title), findsOneWidget);
    }
    // Signed-out visitors can't toggle to "mine" — there's nothing real to show.
    expect(find.text('Show mine'), findsNothing);
  });
}
