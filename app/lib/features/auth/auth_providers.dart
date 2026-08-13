import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import 'auth_repository.dart';
import 'member_registration_service.dart';
import 'models.dart';
import 'otp_rate_limiter.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(firebaseAuthProvider)),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final memberRegistrationServiceProvider = Provider<MemberRegistrationService>(
  (ref) => MemberRegistrationService(ref.watch(apiClientProvider)),
);

final otpRateLimiterProvider = Provider<OtpRateLimiter>((ref) => OtpRateLimiter());

final authStateChangesProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

final memberProfileProvider = FutureProvider.autoDispose<MemberProfile?>((
  ref,
) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return null;
  final json = await ref.watch(apiClientProvider).getMember(user.uid);
  return MemberProfile.fromJson(json);
});

/// Sign-up/sign-in via email, wired to [MemberRegistrationService]. State
/// carries the Welcome Reward voucher when a *new* account just registered
/// (null on a plain login, since there's nothing to show).
class AuthController extends Notifier<AsyncValue<WelcomeVoucher?>> {
  @override
  AsyncValue<WelcomeVoucher?> build() => const AsyncData(null);

  Future<void> signUpWithEmail({
    required String email,
    required String password,
    String? name,
    String? phone,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final credential = await ref
          .read(authRepositoryProvider)
          .signUpWithEmail(email: email, password: password);
      return ref
          .read(memberRegistrationServiceProvider)
          .completeSignIn(credential, name: name, phone: phone);
    });
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final credential = await ref
          .read(authRepositoryProvider)
          .signInWithEmail(email: email, password: password);
      return ref
          .read(memberRegistrationServiceProvider)
          .completeSignIn(credential);
    });
  }

  Future<void> sendPasswordResetEmail(String email) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
      return null;
    });
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<WelcomeVoucher?>>(
      AuthController.new,
    );

sealed class PhoneAuthState {
  const PhoneAuthState();
}

class PhoneAuthIdle extends PhoneAuthState {
  const PhoneAuthIdle();
}

class PhoneAuthSending extends PhoneAuthState {
  const PhoneAuthSending();
}

class PhoneAuthCodeSent extends PhoneAuthState {
  const PhoneAuthCodeSent(this.verificationId);
  final String verificationId;
}

class PhoneAuthVerifying extends PhoneAuthState {
  const PhoneAuthVerifying();
}

class PhoneAuthSuccess extends PhoneAuthState {
  const PhoneAuthSuccess(this.welcomeVoucher);
  final WelcomeVoucher? welcomeVoucher;
}

class PhoneAuthError extends PhoneAuthState {
  const PhoneAuthError(this.message);
  final String message;
}

/// Blocked by [OtpRateLimiter] — kept distinct from [PhoneAuthError] so the
/// UI can render a localized message from [wait] instead of baking English
/// text into a Riverpod controller, which has no BuildContext to localize
/// with.
class PhoneAuthCooldown extends PhoneAuthState {
  const PhoneAuthCooldown(this.wait);
  final Duration wait;
}

class PhoneAuthController extends Notifier<PhoneAuthState> {
  @override
  PhoneAuthState build() => const PhoneAuthIdle();

  Future<void> sendOtp(String phoneNumber) async {
    final limiter = ref.read(otpRateLimiterProvider);
    final wait = await limiter.checkCooldown(phoneNumber);
    if (wait != null) {
      state = PhoneAuthCooldown(wait);
      return;
    }

    state = const PhoneAuthSending();
    try {
      await limiter.recordAttempt(phoneNumber);
      await ref
          .read(authRepositoryProvider)
          .sendPhoneOtp(
            phoneNumber: phoneNumber,
            onCodeSent: (verificationId) {
              state = PhoneAuthCodeSent(verificationId);
            },
            onFailed: (error) {
              state = PhoneAuthError(
                error.message ?? 'Phone verification failed.',
              );
            },
            onAutoVerified: (credential) async {
              state = const PhoneAuthVerifying();
              final voucher = await ref
                  .read(memberRegistrationServiceProvider)
                  .completeSignIn(credential);
              state = PhoneAuthSuccess(voucher);
            },
          );
    } catch (e) {
      state = PhoneAuthError(e.toString());
    }
  }

  Future<void> confirmOtp(String smsCode) async {
    final current = state;
    if (current is! PhoneAuthCodeSent) return;
    state = const PhoneAuthVerifying();
    try {
      final credential = await ref
          .read(authRepositoryProvider)
          .confirmPhoneOtp(
            verificationId: current.verificationId,
            smsCode: smsCode,
          );
      final voucher = await ref
          .read(memberRegistrationServiceProvider)
          .completeSignIn(credential);
      state = PhoneAuthSuccess(voucher);
    } catch (e) {
      state = PhoneAuthError(e.toString());
    }
  }

  void reset() => state = const PhoneAuthIdle();
}

final phoneAuthControllerProvider =
    NotifierProvider<PhoneAuthController, PhoneAuthState>(
      PhoneAuthController.new,
    );
