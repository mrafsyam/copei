import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'order_models.dart';

/// Polls the order status every 5 seconds — Apps Script Web Apps have no
/// push/webhook mechanism to the client, so polling is the simplest way to
/// get a "live" status screen. Cheap enough at this app's order volume
/// (see requirements.md's concurrency notes).
final orderStatusProvider = StreamProvider.autoDispose.family<OrderSummary, String>((
  ref,
  orderId,
) {
  final apiClient = ref.watch(apiClientProvider);
  late final StreamController<OrderSummary> controller;
  Timer? timer;

  Future<void> poll() async {
    try {
      final json = await apiClient.getOrderStatus(orderId);
      controller.add(OrderSummary.fromJson(json));
    } catch (e, st) {
      controller.addError(e, st);
    }
  }

  controller = StreamController<OrderSummary>(
    onListen: () {
      poll();
      timer = Timer.periodic(const Duration(seconds: 5), (_) => poll());
    },
    onCancel: () => timer?.cancel(),
  );

  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });

  return controller.stream;
});

final memberOrdersProvider = FutureProvider.autoDispose<List<OrderSummary>>((
  ref,
) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return [];
  final raw = await ref.watch(apiClientProvider).getMemberOrders(user.uid);
  return raw
      .map((e) => OrderSummary.fromJson(e as Map<String, dynamic>))
      .toList();
});
