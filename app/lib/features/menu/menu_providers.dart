import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'menu_data.dart';
import 'menu_models.dart';

/// The menu, bundled in the app (see menu_data.dart). Overridable in tests.
final menuProvider = Provider<List<MenuItem>>((ref) => copeiMenu);

/// Menu items grouped by category, in menu-board order.
final menuByCategoryProvider = Provider<Map<String, List<MenuItem>>>((ref) {
  final map = <String, List<MenuItem>>{};
  for (final item in ref.watch(menuProvider)) {
    map.putIfAbsent(item.category, () => []).add(item);
  }
  return map;
});
