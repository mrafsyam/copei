import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/locale_provider.dart';
import 'features/admin/admin_gate_screen.dart';
import 'features/auth/auth_providers.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth/sign_in_chooser_screen.dart';
import 'features/cart/cart_providers.dart';
import 'features/cart/cart_screen.dart';
import 'features/menu/menu_screen.dart';
import 'features/notifications/notification_center_screen.dart';
import 'features/notifications/push_registration.dart';
import 'features/order/order_history_screen.dart';
import 'features/order/order_status_screen.dart';
import 'features/outlet/visit_us_screen.dart';
import 'firebase_options.dart';
import 'l10n/gen/app_localizations.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/illustrations.dart';

const _seenLaunchPromptKey = 'seen_launch_prompt';

final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeShell()),
    // A real, bookmarkable URL — this is the guest "shareable tracking
    // link" from requirements.md §3.6. Also doubles as the order
    // confirmation screen right after checkout.
    GoRoute(
      path: '/order/:orderId',
      builder: (context, state) =>
          OrderStatusScreen(orderId: state.pathParameters['orderId']!),
    ),
    // Phase 7 admin panel. AdminGateScreen itself decides between login,
    // "not authorized", or the dashboard — see its doc comment.
    GoRoute(path: '/admin', builder: (context, state) => const AdminGateScreen()),
  ],
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Deliberately non-fatal AND time-bounded: ordering as a guest must keep
  // working even when Firebase isn't configured yet (placeholder values in
  // firebase_options.dart, pending setup-instructions/02) or is
  // unreachable. A plain try/catch isn't enough on its own — on Flutter
  // Web, firebase_core fetches the Firebase JS SDK from Google's CDN via a
  // dynamic import, and when that fetch fails outright (no network, CDN
  // unreachable), the returned Future never resolves *or* rejects; it just
  // hangs, so `await` alone would block runApp() forever with no
  // exception to catch. The explicit timeout forces us to give up and
  // continue regardless. Firebase-dependent features (sign-in, profile,
  // push) degrade to "signed out" on their own when Firebase isn't
  // available; see authStateChangesProvider.
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 8));
  } catch (error, stackTrace) {
    debugPrint('Firebase.initializeApp failed (expected until Step 2 of '
        'setup-instructions/ is done): $error\n$stackTrace');
  }
  runApp(
    ProviderScope(
      // Riverpod 3's default is to silently retry a failed
      // Future/StreamProvider with exponential backoff rather than
      // surfacing the error — from the user's perspective that's
      // indistinguishable from a stuck spinner (confirmed by instrumenting
      // menuProvider: it was failing and retrying every few seconds while
      // the UI just kept showing a loading state). For an ordering app,
      // an immediate, visible error beats a silent retry loop, so retries
      // are disabled app-wide; screens show their `.when(error: ...)`
      // branch on the first failure instead.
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

/// Home screen: the menu (Phase 3), with sign-in/profile access and a
/// one-time "join the club" prompt for signed-out users in the app bar,
/// per requirements.md's "nudge, don't gate" login policy (Phase 2).
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowLaunchPrompt());
  }

  Future<void> _maybeShowLaunchPrompt() async {
    if (ref.read(authStateChangesProvider).value != null) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_seenLaunchPromptKey) ?? false) return;
    await prefs.setBool(_seenLaunchPromptKey, true);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.joinClubTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(l10n.joinClubBody, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.notNow),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _openSignIn();
                    },
                    child: Text(l10n.signUp),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openSignIn() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SignInChooserScreen()),
    );
  }

  void _openProfile() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
  }

  void _openCart() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const CartScreen()));
  }

  void _openOrderHistory() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const OrderHistoryScreen()),
    );
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationCenterScreen()),
    );
  }

  void _openVisitUs() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const VisitUsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateChangesProvider).value;
    final cartCount = ref.watch(cartItemCountProvider);
    final l10n = AppLocalizations.of(context)!;
    // Fire-and-forget: registers this device's FCM token once per
    // sign-in. See push_registration.dart for why failures are swallowed.
    ref.watch(pushRegistrationProvider);

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            const CopeiMark(size: 34),
            const SizedBox(width: 10),
            Text(
              l10n.appTitle,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 19,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront),
            tooltip: l10n.tooltipVisitUs,
            onPressed: _openVisitUs,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: l10n.tooltipNotifications,
            onPressed: _openNotifications,
          ),
          if (user != null)
            IconButton(
              icon: const Icon(Icons.receipt_long),
              tooltip: l10n.tooltipOrderHistory,
              onPressed: _openOrderHistory,
            ),
          IconButton(
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              // redDark, not red — white text on plain red falls short of
              // WCAG AA contrast at this badge's small text size.
              backgroundColor: AppColors.redDark,
              child: const Icon(Icons.shopping_cart),
            ),
            tooltip: l10n.tooltipCart,
            onPressed: _openCart,
          ),
          if (user == null)
            // Icon-only, not a text button: on common phone widths (e.g.
            // 412px/Android), the AppBar's title + 3 actions overflowed
            // with "Sign In" as text — confirmed by testing at that exact
            // width. Matches the icon-only style of the other actions.
            IconButton(
              icon: const Icon(Icons.login),
              tooltip: l10n.tooltipSignIn,
              onPressed: _openSignIn,
            )
          else
            IconButton(
              icon: const Icon(Icons.person),
              tooltip: l10n.tooltipProfile,
              onPressed: _openProfile,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _HeroBanner(signedIn: user != null),
          const Expanded(child: MenuScreen()),
        ],
      ),
    );
  }
}

/// The gradient welcome banner above the menu — brand mark, a
/// time-of-day-aware greeting, and a wavy scalloped bottom edge over a
/// scattered coffee-bean texture, so the very first thing a visitor sees
/// says "coffee shop," not "generic app list."
class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.signedIn});

  final bool signedIn;

  String _greeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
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
                        signedIn
                            ? l10n.homeGreetingMember(_greeting(l10n))
                            : l10n.homeGreetingGuest(_greeting(l10n)),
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
