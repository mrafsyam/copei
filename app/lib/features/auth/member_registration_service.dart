import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';
import 'models.dart';

const pendingGuestPhoneKey = 'pending_guest_phone';

/// Bridges Firebase sign-in with the backend: on a brand-new account,
/// creates the Members row and issues the Welcome Reward, then backfills
/// stamps for any guest order placed in the last hour (see
/// requirements.md's guest→member conversion policy). Phase 3's guest
/// checkout is expected to write [pendingGuestPhoneKey] via
/// SharedPreferences when a guest places an order; this is the consumer
/// side of that seam — there's nothing to convert until that exists.
class MemberRegistrationService {
  MemberRegistrationService(this._apiClient);

  final ApiClient _apiClient;

  Future<WelcomeVoucher?> completeSignIn(
    UserCredential credential, {
    String? name,
    String? phone,
  }) async {
    final user = credential.user;
    if (user == null) return null;
    if (!(credential.additionalUserInfo?.isNewUser ?? false)) return null;

    final registration = RegisterMemberResult.fromJson(
      await _apiClient.registerMember(
        memberId: user.uid,
        name: name ?? user.displayName ?? '',
        email: user.email,
        phone: phone ?? user.phoneNumber,
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    final pendingGuestPhone = prefs.getString(pendingGuestPhoneKey);
    if (pendingGuestPhone != null) {
      try {
        await _apiClient.convertGuestOrders(
          memberId: registration.memberId,
          guestPhone: pendingGuestPhone,
        );
      } catch (_) {
        // Best-effort — a missed backfill shouldn't block sign-up.
      }
      await prefs.remove(pendingGuestPhoneKey);
    }

    return registration.welcomeVoucher;
  }
}
