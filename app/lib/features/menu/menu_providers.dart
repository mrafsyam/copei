import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'dummy_menu.dart';
import 'menu_cache.dart';
import 'menu_models.dart';

final menuCacheProvider = Provider<MenuCache>((ref) => MenuCache());

/// Where a resolved [MenuResult]'s items actually came from — the menu
/// screen uses this to decide whether (and what) fallback banner to show.
enum MenuSource {
  /// A successful live fetch just now.
  live,

  /// The live fetch failed; falling back to the last successfully fetched
  /// menu, persisted locally (see `MenuCache`).
  cache,

  /// Both the live fetch and the cache failed (most commonly: no backend
  /// deployed yet, so there was never anything to cache) — falling back to
  /// the bundled sample menu (see `dummy_menu.dart`) so there's still a
  /// real-looking menu to browse instead of a bare error.
  dummy,
}

/// The live/cached/sample menu fetch, and (when cached) when that
/// snapshot was taken — the menu screen surfaces this so a fallback
/// banner only shows up when the data actually isn't live.
class MenuResult {
  const MenuResult({required this.items, required this.source, this.cachedAt});

  final List<MenuItem> items;
  final MenuSource source;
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
    return MenuResult(items: items, source: MenuSource.live);
  } catch (error) {
    final cached = await cache.load();
    if (cached != null) {
      return MenuResult(
        items: cached.items,
        source: MenuSource.cache,
        cachedAt: cached.fetchedAt,
      );
    }
    return MenuResult(items: buildDummyMenu(), source: MenuSource.dummy);
  }
});

class MenuByCategory {
  const MenuByCategory({
    required this.categories,
    required this.source,
    this.cachedAt,
  });

  final Map<String, List<MenuItem>> categories;
  final MenuSource source;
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
      source: result.source,
      cachedAt: result.cachedAt,
    );
  });
});
