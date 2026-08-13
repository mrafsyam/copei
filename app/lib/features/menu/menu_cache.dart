import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'menu_models.dart';

/// Persists the last successfully fetched menu so the menu screen can keep
/// showing *something* under flaky/no connectivity instead of just an error
/// — a "stay usable with slightly stale data" cache, not a general offline
/// mode (placing an order still needs a live connection).
class MenuCache {
  static const _itemsKey = 'menu_cache_items_v1';
  static const _fetchedAtKey = 'menu_cache_fetched_at_v1';

  Future<void> save(List<MenuItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _itemsKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(_fetchedAtKey, DateTime.now().toIso8601String());
  }

  Future<CachedMenu?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_itemsKey);
    if (raw == null) return null;
    final decoded = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final fetchedAtRaw = prefs.getString(_fetchedAtKey);
    return CachedMenu(
      items: decoded.map(MenuItem.fromJson).toList(),
      fetchedAt: fetchedAtRaw == null ? null : DateTime.parse(fetchedAtRaw),
    );
  }
}

class CachedMenu {
  const CachedMenu({required this.items, required this.fetchedAt});

  final List<MenuItem> items;
  final DateTime? fetchedAt;
}
