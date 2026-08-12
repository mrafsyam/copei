import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/auth_providers.dart';
import 'admin_models.dart';

/// Whether the currently signed-in Firebase user is active staff, and if
/// so, who. `null` covers both "signed out" and "signed in but not staff"
/// — [AdminGateScreen] tells those apart by also watching
/// [authStateChangesProvider].
///
/// This re-runs `staffLookup` every time the Firebase user changes (sign
/// in/out), which is exactly the bootstrapping check
/// `StaffService_lookup` on the backend was built for: it only needs
/// `apiKey`, not `requireStaff_`, because staff-ness is what it's
/// determining.
final adminStaffInfoProvider = FutureProvider.autoDispose<StaffInfo?>((
  ref,
) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user?.email == null) return null;
  try {
    final json = await ref.watch(apiClientProvider).staffLookup(user!.email!);
    return StaffInfo.fromJson(json);
  } on ApiException {
    // Signed in, but not (or no longer) an active Staff row.
    return null;
  }
});

final _staffEmailProvider = Provider.autoDispose<String>((ref) {
  final staff = ref.watch(adminStaffInfoProvider).value;
  if (staff == null) {
    throw StateError('adminApiClientProvider used without a signed-in staff member.');
  }
  return staff.email;
});

final adminOrdersProvider = FutureProvider.autoDispose<List<AdminOrderSummary>>((
  ref,
) async {
  final staffEmail = ref.watch(_staffEmailProvider);
  final rows = await ref.watch(apiClientProvider).getAllOrders(staffEmail);
  return rows
      .cast<Map<String, dynamic>>()
      .map(AdminOrderSummary.fromJson)
      .toList();
});

final adminMenuItemsProvider = FutureProvider.autoDispose<List<AdminMenuItem>>((
  ref,
) async {
  final staffEmail = ref.watch(_staffEmailProvider);
  final rows = await ref.watch(apiClientProvider).getAllMenuItems(staffEmail);
  return rows.cast<Map<String, dynamic>>().map(AdminMenuItem.fromJson).toList();
});

final adminReportProvider = FutureProvider.autoDispose<AdminReport>((ref) async {
  final staffEmail = ref.watch(_staffEmailProvider);
  final json = await ref.watch(apiClientProvider).getReport(staffEmail);
  return AdminReport.fromJson(json);
});

final adminLoyaltyConfigProvider =
    FutureProvider.autoDispose<List<LoyaltyConfigEntry>>((ref) async {
      final staffEmail = ref.watch(_staffEmailProvider);
      final rows = await ref
          .watch(apiClientProvider)
          .getAllLoyaltyConfig(staffEmail);
      return rows
          .cast<Map<String, dynamic>>()
          .map(LoyaltyConfigEntry.fromJson)
          .toList();
    });

final adminRewardsProvider = FutureProvider.autoDispose<List<AdminReward>>((
  ref,
) async {
  final staffEmail = ref.watch(_staffEmailProvider);
  final rows = await ref.watch(apiClientProvider).getAllRewards(staffEmail);
  return rows.cast<Map<String, dynamic>>().map(AdminReward.fromJson).toList();
});
