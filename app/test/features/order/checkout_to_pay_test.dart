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
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

Widget _app(ProviderContainer container, DateTime now) {
  final router = GoRouter(
    initialLocation: '/checkout',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('HOME'))),
      GoRoute(path: '/checkout', builder: (_, _) => CheckoutScreen(now: () => now)),
      GoRoute(path: '/pay', builder: (_, _) => const PayScreen()),
      GoRoute(path: '/cart', builder: (_, _) => const Scaffold(body: Text('CART'))),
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
  container.read(cartControllerProvider.notifier).addItem(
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

/// Records links instead of opening them.
class _FakeLauncher extends UrlLauncherPlatform {
  final launched = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return true;
  }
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

/// Scrolls the page's list until [finder] is built and on screen.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(finder, find.byType(ListView).first, const Offset(0, -150));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await _scrollTo(tester, finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late _FakeLauncher launcher;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
  });

  testWidgets('Continue to payment opens step 1 and keeps the cart', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();

    await _fillDetails(tester, phone: '+60 12 345 6789');
    await _scrollTo(tester, find.text('+ Extra Shot'));
    expect(find.text('1x Latte (Iced)'), findsOneWidget);
    // Pinned at the bottom, visible without scrolling.
    expect(find.text('Continue to payment').hitTestable(), findsOneWidget);
    // Open at 8 PM: ASAP is already chosen.
    expect(find.text('ASAP (about 10 min)'), findsOneWidget);
    expect(find.text('Copei will confirm the time on WhatsApp.'), findsOneWidget);

    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();

    expect(find.text('1. Pay by DuitNow QR'), findsOneWidget);
    expect(find.text('Save QR to phone'), findsOneWidget);
    expect(find.text('Unlocks after you pay.'), findsOneWidget);
    expect(find.text('Send order on WhatsApp'), findsNothing);
    expect(find.text('RM 13.00'), findsWidgets);
    // The cart stays until the order is sent.
    expect(container.read(cartControllerProvider), hasLength(1));
    final saved = container.read(pendingOrderProvider).value!;
    expect(saved.stage, OrderStage.placed);
    expect(saved.whatsAppMessage, contains('1x Latte (Iced) + Extra Shot - RM 13.00'));
    expect(saved.whatsAppMessage, contains('Name: Ali'));
    expect(saved.whatsAppMessage, contains('Phone: 012-345 6789'));
    expect(saved.whatsAppMessage, contains('Pickup: ASAP (about 10 min)'));
  });

  testWidgets('pay, then send on WhatsApp, then confirm it was sent', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    await _fillDetails(tester);
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text("I've paid"));
    expect(find.text('Paid RM 13.00 by DuitNow QR'), findsOneWidget);
    expect(find.text('Edit order'), findsNothing);

    await _tapVisible(tester, find.text('Send order on WhatsApp'));
    expect(launcher.launched.single, startsWith('https://wa.me/601160805779?text='));
    expect(Uri.parse(launcher.launched.single).queryParameters['text'],
        endsWith('Paid by DuitNow QR. Receipt attached.'));
    expect(find.text('Did you press Send in WhatsApp?'), findsOneWidget);

    // "Not yet" hides the question; the button is still there.
    await _tapVisible(tester, find.text('Not yet'));
    expect(find.text('Did you press Send in WhatsApp?'), findsNothing);
    await _tapVisible(tester, find.text('Send order on WhatsApp'));
    await _tapVisible(tester, find.text('Yes, I sent it'));

    expect(find.text('Order sent'), findsOneWidget);
    expect(container.read(pendingOrderProvider).value!.stage, OrderStage.sent);
    expect(container.read(cartControllerProvider), isEmpty);
  });

  testWidgets('Edit order puts the drinks back in the cart', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    await _fillDetails(tester);
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    // As if the browser reloaded while in the banking app.
    container.read(cartControllerProvider.notifier).clear();

    await _tapVisible(tester, find.text('Edit order'));
    expect(find.text('CART'), findsOneWidget);
    expect(container.read(cartControllerProvider).single.title, 'Latte (Iced)');
    expect(container.read(pendingOrderProvider).value, isNull);
  });

  testWidgets('Start a new order asks first', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    await _fillDetails(tester);
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();

    await _tapVisible(tester, find.text('Start a new order'));
    expect(find.text('Start a new order?'), findsOneWidget);
    await tester.tap(find.text('Keep this order'));
    await tester.pumpAndSettle();
    expect(container.read(pendingOrderProvider).value, isNotNull);

    await _tapVisible(tester, find.text('Start a new order'));
    await tester.tap(find.text('Start new'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(container.read(pendingOrderProvider).value, isNull);
    expect(container.read(cartControllerProvider), isEmpty);
  });

  testWidgets('shows each field error under its field', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 20)));
    await tester.pumpAndSettle();
    expect(find.text('Name *'), findsOneWidget);
    expect(find.text('Phone number *'), findsOneWidget);

    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your name.'), findsOneWidget);
    expect(find.text('Please enter your phone number.'), findsOneWidget);

    await _fillDetails(tester, phone: 'abc');
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter your name.'), findsNothing);
    expect(find.text('Enter a Malaysian mobile number, like 012-345 6789.'), findsOneWidget);
    expect(find.text('1. Pay by DuitNow QR'), findsNothing);
  });

  testWidgets('when closed: no ASAP, only tonight\'s times, and one must be picked', (
    tester,
  ) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    // Friday noon: closed until 5 PM.
    await tester.pumpWidget(_app(container, DateTime(2026, 12, 4, 12)));
    await tester.pumpAndSettle();
    expect(find.textContaining("We're closed right now"), findsOneWidget);
    expect(find.text('ASAP (about 10 min)'), findsNothing);
    expect(find.text('5:00 PM'), findsOneWidget);
    expect(find.text('1:30 AM (Sat)'), findsOneWidget);
    expect(find.text('2:00 AM (Sat)'), findsNothing);
    expect(find.text('4:30 PM'), findsNothing);

    await _fillDetails(tester);
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(find.text('Please choose a pickup time.'), findsOneWidget);

    await _tapVisible(tester, find.text('9:30 PM'));
    await tester.tap(find.text('Continue to payment'));
    await tester.pumpAndSettle();
    expect(container.read(pendingOrderProvider).value!.pickup, '9:30 PM, Fri 4 Dec');
  });

  testWidgets('late at night only the times before closing are offered', (tester) async {
    _phoneSize(tester);
    final container = _containerWithLatte();
    addTearDown(container.dispose);

    await tester.pumpWidget(_app(container, DateTime(2026, 12, 5, 0, 40)));
    await tester.pumpAndSettle();
    expect(find.text('ASAP (about 10 min)'), findsOneWidget);
    expect(find.text('1:00 AM'), findsOneWidget);
    expect(find.text('1:30 AM'), findsOneWidget);
    expect(find.text('12:30 AM'), findsNothing);
    expect(find.text('5:00 PM'), findsNothing);
  });
}
