import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'theme/app_theme.dart';

void main() {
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
/// out in Phase 3 (see plan.md); this just confirms the app shell, theme,
/// and Riverpod wiring are working end to end.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  static const _categories = [
    'Latte',
    'Hiyodori Matcha',
    'Mocktail',
    'Chocolate',
    'Favourite',
    'Tea & Soda',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Copei Coffee')),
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
