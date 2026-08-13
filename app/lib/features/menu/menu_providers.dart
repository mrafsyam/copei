import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'menu_cache.dart';
import 'menu_models.dart';

final menuCacheProvider = Provider<MenuCache>((ref) => MenuCache());

/// The live-vs-cached menu fetch, and (when cached) when that snapshot was
/// taken — the menu screen surfaces this so a stale-data banner only shows
/// up when it's actually stale, not on every load.
class MenuResult {
  const MenuResult({
    required this.items,
    required this.isFromCache,
    this.cachedAt,
  });

  final List<MenuItem> items;
  final bool isFromCache;
  final DateTime? cachedAt;
}

final menuProvider = FutureProvider<MenuResult>((ref) async {
  final cache = ref.watch(menuCacheProvider);
  try {
    final raw = await ref.watch(apiClientProvider).getMenu();
    final items = raw
        .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
        .toList();
    await cache.save(items);
    return MenuResult(items: items, isFromCache: false);
  } catch (error) {
    final cached = await cache.load();
    if (cached == null) rethrow;
    return MenuResult(
      items: cached.items,
      isFromCache: true,
      cachedAt: cached.fetchedAt,
    );
  }
});

class MenuByCategory {
  const MenuByCategory({
    required this.categories,
    required this.isFromCache,
    this.cachedAt,
  });

  final Map<String, List<MenuItem>> categories;
  final bool isFromCache;
  final DateTime? cachedAt;
}

final menuByCategoryProvider = Provider<AsyncValue<MenuByCategory>>((ref) {
  return ref.watch(menuProvider).whenData((result) {
    final map = <String, List<MenuItem>>{};
    for (final item in result.items) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return MenuByCategory(
      categories: map,
      isFromCache: result.isFromCache,
      cachedAt: result.cachedAt,
    );
  });
});
