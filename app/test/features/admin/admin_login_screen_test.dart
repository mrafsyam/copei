import 'package:copei_coffee/features/admin/admin_login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap() {
    return const ProviderScope(
      child: MaterialApp(home: AdminLoginScreen()),
    );
  }

  testWidgets('renders the staff email/password fields and a Sign In button', (tester) async {
    await tester.pumpWidget(wrap());
    expect(find.text('Copei Coffee Admin'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Staff email'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('shows a validation error and does not crash when submitted empty', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Enter both email and password.'), findsOneWidget);
  });

  testWidgets('shows a validation error when only the email is filled in', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.enterText(
      find.widgetWithText(TextField, 'Staff email'),
      'staff@example.com',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    expect(find.text('Enter both email and password.'), findsOneWidget);
  });
}
