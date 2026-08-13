import 'package:copei_coffee/features/auth/otp_rate_limiter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OtpRateLimiter', () {
    test('allows the first send for a number', () async {
      final limiter = OtpRateLimiter();
      expect(await limiter.checkCooldown('+60123456789'), isNull);
    });

    test('blocks a second send inside the cooldown window', () async {
      final limiter = OtpRateLimiter();
      await limiter.recordAttempt('+60123456789');
      final wait = await limiter.checkCooldown('+60123456789');
      expect(wait, isNotNull);
      expect(wait!.inSeconds, greaterThan(0));
      expect(wait.inSeconds, lessThanOrEqualTo(OtpRateLimiter.cooldown.inSeconds));
    });

    test('does not block a different number', () async {
      final limiter = OtpRateLimiter();
      await limiter.recordAttempt('+60123456789');
      expect(await limiter.checkCooldown('+60198765432'), isNull);
    });

    test('caps attempts within the rolling window', () async {
      final limiter = OtpRateLimiter();
      const number = '+60123456789';
      for (var i = 0; i < OtpRateLimiter.maxAttemptsPerWindow; i++) {
        await limiter.recordAttempt(number);
      }
      final wait = await limiter.checkCooldown(number);
      expect(wait, isNotNull);
      // Should be blocked by the window cap, not just the short cooldown.
      expect(wait!.inSeconds, greaterThan(OtpRateLimiter.cooldown.inSeconds));
    });
  });

  group('formatWait', () {
    test('renders sub-minute waits in seconds', () {
      expect(formatWait(const Duration(seconds: 42)), '42s');
    });

    test('renders longer waits in minutes', () {
      expect(formatWait(const Duration(minutes: 3, seconds: 10)), '4 min');
    });
  });
}
