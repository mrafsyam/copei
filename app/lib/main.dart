import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/locale_provider.dart';
import 'core/currency.dart';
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
      body: Column(
        children: [
          const _HeroBanner(),
          if (pendingOrder != null) _PendingOrderBanner(total: pendingOrder.total),
          const Expanded(child: MenuScreen()),
        ],
      ),
    );
  }
}

/// Brings the customer back to the Pay screen for an order they placed
/// but may not have sent or paid yet.
class _PendingOrderBanner extends StatelessWidget {
  const _PendingOrderBanner({required this.total});

  final double total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.go('/pay'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const Icon(Icons.qr_code_2, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.homePendingOrder(formatMyr(total)),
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

/// The gradient welcome banner above the menu — brand mark, a
/// time-of-day-aware greeting, and a wavy scalloped bottom edge over a
/// scattered coffee-bean texture, so the very first thing a visitor sees
/// says "coffee shop," not "generic app list."
class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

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
                      const SizedBox(height: 4),
                      Text(
                        l10n.heroSubtitle,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.inkSoft,
                        ),
                      ),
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
