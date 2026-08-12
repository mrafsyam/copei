import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class CopeiCoffeeApp extends StatelessWidget {
  const CopeiCoffeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Copei Coffee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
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
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Join the Copei Coffee Club',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text(
              'Sign up for a free Buy 1 Free 1 welcome voucher and start '
              'earning stamps on every order.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Not now'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      _openSignIn();
                    },
                    child: const Text('Sign up'),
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
              'Copei Coffee',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 19,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront),
            tooltip: 'Visit Us',
            onPressed: _openVisitUs,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: _openNotifications,
          ),
          if (user != null)
            IconButton(
              icon: const Icon(Icons.receipt_long),
              tooltip: 'Order History',
              onPressed: _openOrderHistory,
            ),
          IconButton(
            icon: Badge(
              label: Text('$cartCount'),
              isLabelVisible: cartCount > 0,
              backgroundColor: AppColors.red,
              child: const Icon(Icons.shopping_cart),
            ),
            tooltip: 'Cart',
            onPressed: _openCart,
          ),
          if (user == null)
            // Icon-only, not a text button: on common phone widths (e.g.
            // 412px/Android), the AppBar's title + 3 actions overflowed
            // with "Sign In" as text — confirmed by testing at that exact
            // width. Matches the icon-only style of the other actions.
            IconButton(
              icon: const Icon(Icons.login),
              tooltip: 'Sign In',
              onPressed: _openSignIn,
            )
          else
            IconButton(
              icon: const Icon(Icons.person),
              tooltip: 'Profile',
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

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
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
                        '$_greeting${signedIn ? '' : ', friend'}!',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Freshly brewed, always on time ☕',
                        style: TextStyle(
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
