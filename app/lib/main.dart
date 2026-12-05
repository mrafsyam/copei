import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'core/locale_provider.dart';
import 'core/currency.dart';
import 'core/navigation.dart';
import 'core/outlet_info.dart';
import 'features/cart/cart_providers.dart';
import 'features/cart/cart_screen.dart';
import 'features/menu/menu_screen.dart';
import 'features/order/pay_screen.dart';
import 'features/order/pending_order.dart';
import 'features/outlet/visit_us_screen.dart';
import 'l10n/gen/app_localizations.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/illustrations.dart';

final _router = GoRouter(
  navigatorKey: rootNavigatorKey,
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeShell()),
    // Its own URL, so a browser reload while the customer is in their
    // banking app lands back on the Pay screen.
    GoRoute(path: '/pay', builder: (context, state) => const PayScreen()),
  ],
);

void main() {
  runApp(
    ProviderScope(
      // Riverpod 3 retries failed providers silently by default; show
      // errors straight away instead.
      retry: (retryCount, error) => null,
      child: const CopeiCoffeeApp(),
    ),
  );
}
class CopeiCoffeeApp extends ConsumerWidget {
  const CopeiCoffeeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: ref.watch(localeProvider),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: _router,
    );
  }
}

/// Home screen: the menu, with Visit Us, language and cart in the app bar,
/// and a banner back to the Pay screen while an order is waiting there.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartItemCountProvider);
    final pendingOrder = ref.watch(pendingOrderProvider).value;
    final l10n = AppLocalizations.of(context)!;
    final isMalay = Localizations.localeOf(context).languageCode == 'ms';

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            const CopeiMark(size: 34),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                l10n.appTitle,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => ref
                .read(localeProvider.notifier)
                .setLocale(Locale(isMalay ? 'en' : 'ms')),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            child: Text(
              isMalay ? 'EN' : 'BM',
              semanticsLabel: l10n.tooltipSwitchLanguage,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.storefront),
            tooltip: l10n.tooltipVisitUs,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const VisitUsScreen()),
            ),
          ),
          IconButton(
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              // redDark, not red: white text on plain red falls short of
              // WCAG AA contrast at this badge's small text size.
              backgroundColor: AppColors.redDark,
              child: const Icon(Icons.shopping_cart),
            ),
            tooltip: l10n.tooltipCart,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CartScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      // The hero and the order banner scroll away with the menu; the
      // category chips stay pinned (see MenuScreen).
      body: MenuScreen(
        header: [
          const SliverToBoxAdapter(child: _HeroBanner()),
          if (pendingOrder != null)
            SliverToBoxAdapter(child: _PendingOrderBanner(order: pendingOrder)),
        ],
      ),
    );
  }
}

/// Brings the customer back to the Pay screen for an order they haven't
/// sent yet, or tells them it's sent once they've said so.
class _PendingOrderBanner extends StatelessWidget {
  const _PendingOrderBanner({required this.order});

  final PendingOrder order;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sentAt = order.sentAt;
    final text = sentAt == null
        ? l10n.homePendingOrder(formatMyr(order.total))
        : l10n.homeOrderSent(DateFormat('h:mm a').format(sentAt));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: sentAt == null ? AppColors.ink : AppColors.success,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.go('/pay'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  sentAt == null ? Icons.qr_code_2 : Icons.check_circle,
                  color: Colors.white,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Open now · until 2 AM" or "Closed · opens 5 PM…", so customers know
/// before they build an order.
class _OpenStatus extends StatelessWidget {
  const _OpenStatus({required this.isOpen});

  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isOpen ? AppColors.success : AppColors.redDark,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            isOpen ? l10n.homeOpenNow : l10n.homeClosedNow,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// The gradient welcome banner above the menu — brand mark, a
/// time-of-day-aware greeting, and a wavy scalloped bottom edge over a
/// scattered coffee-bean texture, so the very first thing a visitor sees
/// says "coffee shop," not "generic app list."
class _HeroBanner extends StatefulWidget {
  const _HeroBanner();

  @override
  State<_HeroBanner> createState() => _HeroBannerState();
}

class _HeroBannerState extends State<_HeroBanner> {
  // Re-checks the open/closed line every minute, so it flips at 5 PM and
  // 2 AM without a reload.
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _greeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    // Copei is open 5 PM to 2 AM, so the small hours are still "evening".
    if (hour < 5) return l10n.greetingEvening;
    if (hour < 12) return l10n.greetingMorning;
    if (hour < 17) return l10n.greetingAfternoon;
    return l10n.greetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ClipPath(
      clipper: const WaveBottomClipper(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 18, 16, 44),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: AppColors.heroGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: BeanPattern(color: AppColors.ink, opacity: 0.08),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeGreetingGuest(_greeting(l10n)),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _OpenStatus(isOpen: OutletInfo.isOpen(DateTime.now())),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const CopeiMark(size: 60, steam: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
