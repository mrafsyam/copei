import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'item_detail_screen.dart';
import 'menu_models.dart';
import 'menu_providers.dart';

class MenuScreen extends ConsumerWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuAsync = ref.watch(menuByCategoryProvider);

    return menuAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not load the menu: $error', textAlign: TextAlign.center),
        ),
      ),
      data: (byCategory) {
        if (byCategory.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No items on the menu yet — check back soon.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Promotional menu card (image menu) at the top of the menu screen.
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/menu/copei_menu.jpg',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: 16),
            for (final entry in byCategory.entries) ...[
              Text(
                entry.key,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              for (final item in entry.value) _MenuItemTile(item: item),
              const SizedBox(height: 16),
            ],
          ],
        );
      },
    );
  }
}

class _MenuItemTile extends StatelessWidget {
  const _MenuItemTile({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final price = item.startingPrice;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        title: Text(item.name),
        subtitle: item.description.isEmpty ? null : Text(item.description),
        leading: item.badge == null
            ? null
            : Tooltip(
                message: item.badge!,
                child: const Icon(Icons.thumb_up, color: Colors.green),
              ),
        trailing: price == null
            ? null
            : Text(
                'RM${price.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ItemDetailScreen(item: item),
          ),
        ),
      ),
    );
  }
}
