import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'notification_models.dart';

/// A signed-in member's real notification feed (`GET action=notifications`).
/// `null` (rather than an empty list) means "not signed in" — the screen
/// distinguishes that from "signed in, zero notifications yet" to decide
/// whether to offer the dummy-data preview.
final notificationsProvider = FutureProvider.autoDispose<List<NotificationItem>?>((
  ref,
) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return null;
  final rows = await ref.watch(apiClientProvider).getNotifications(user.uid);
  return rows.cast<Map<String, dynamic>>().map(NotificationItem.fromJson).toList();
});
