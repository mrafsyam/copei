import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'loyalty_models.dart';

final rewardsProvider = FutureProvider.autoDispose<List<Reward>>((ref) async {
  final raw = await ref.watch(apiClientProvider).getRewards();
  return raw.map((e) => Reward.fromJson(e as Map<String, dynamic>)).toList();
});

final memberVouchersProvider = FutureProvider.autoDispose<List<Voucher>>((
  ref,
) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return [];
  final raw = await ref.watch(apiClientProvider).getMemberVouchers(user.uid);
  return raw.map((e) => Voucher.fromJson(e as Map<String, dynamic>)).toList();
});

/// Vouchers actually offerable at checkout — active and not expired.
final usableVouchersProvider = Provider.autoDispose<AsyncValue<List<Voucher>>>((
  ref,
) {
  return ref
      .watch(memberVouchersProvider)
      .whenData((vouchers) => vouchers.where((v) => v.isUsable).toList());
});

final stampHistoryProvider = FutureProvider.autoDispose<List<StampTransaction>>((
  ref,
) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return [];
  final raw = await ref.watch(apiClientProvider).getStampHistory(user.uid);
  return raw
      .map((e) => StampTransaction.fromJson(e as Map<String, dynamic>))
      .toList();
});
