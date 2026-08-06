import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/auth/auth_providers.dart';
import 'features/auth/profile_screen.dart';
import 'features/auth/sign_in_chooser_screen.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';

const _seenLaunchPromptKey = 'seen_launch_prompt';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fails with placeholder credentials until
  // setup-instructions/02-firebase-project-setup.md is done and
  // firebase_options.dart is updated with real values — expected for now.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: CopeiCoffeeApp()));
}

class CopeiCoffeeApp extends StatelessWidget {
  const CopeiCoffeeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Copei Coffee',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomeShell(),
    );
  }
}

/// Placeholder landing screen. Menu browsing, cart, and ordering are built
/// out in Phase 3 (see plan.md); this exercises the Phase 2 auth wiring —
/// sign-in/profile access from the app bar, and a one-time "join the club"
/// prompt for signed-out users, per requirements.md's "nudge, don't gate"
/// login policy.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  static const _categories = [
    'Latte',
    'Hiyodori Matcha',
    'Mocktail',
    'Chocolate',
    'Favourite',
    'Tea & Soda',
  ];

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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateChangesProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Copei Coffee'),
        actions: [
          if (user == null)
            TextButton(
              onPressed: _openSignIn,
              child: const Text('Sign In', style: TextStyle(color: Colors.white)),
            )
          else
            IconButton(
              icon: const Icon(Icons.person),
              tooltip: 'Profile',
              onPressed: _openProfile,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Menu', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          for (final category in _categories)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(category),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {},
              ),
            ),
        ],
      ),
    );
  }
}
