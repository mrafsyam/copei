import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'menu_models.dart';

final menuProvider = FutureProvider<List<MenuItem>>((ref) async {
  final raw = await ref.watch(apiClientProvider).getMenu();
  return raw
      .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
      .toList();
});

final menuByCategoryProvider = Provider<AsyncValue<Map<String, List<MenuItem>>>>((
  ref,
) {
  return ref.watch(menuProvider).whenData((items) {
    final map = <String, List<MenuItem>>{};
    for (final item in items) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return map;
  });
});
