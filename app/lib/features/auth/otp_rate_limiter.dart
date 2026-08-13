import 'package:shared_preferences/shared_preferences.dart';

/// Client-side throttle on phone-OTP requests. Firebase Auth enforces its
/// own server-side quota, but the in-app "Send code" button had no cooldown
/// at all — nothing stopped a user (or a script driving the web build) from
/// hammering it, which burns through that quota and can be used to spam SMS
/// at a phone number that isn't even the caller's. Adds a per-number
/// cooldown between sends plus a rolling attempt cap, persisted so it
/// survives app restarts (not a security boundary — this is a client, so a
/// determined attacker can bypass it — but it stops accidental
/// double-taps and casual abuse from this app's own UI).
class OtpRateLimiter {
  OtpRateLimiter({SharedPreferences? prefs}) : _prefsOverride = prefs;

  final SharedPreferences? _prefsOverride;

  static const cooldown = Duration(seconds: 60);
  static const maxAttemptsPerWindow = 5;
  static const window = Duration(minutes: 15);

  Future<SharedPreferences> get _prefs async =>
      _prefsOverride ?? await SharedPreferences.getInstance();

  String _key(String phoneNumber) => 'otp_attempts_$phoneNumber';

  /// How long the caller must still wait before another send is allowed,
  /// or null if one can be sent right now.
  Future<Duration?> checkCooldown(String phoneNumber) async {
    final attempts = await _attemptsFor(phoneNumber);
    if (attempts.isEmpty) return null;
    final now = DateTime.now();

    final windowStart = now.subtract(window);
    final recent = attempts.where((t) => t.isAfter(windowStart)).toList();
    if (recent.length >= maxAttemptsPerWindow) {
      final oldest = recent.reduce((a, b) => a.isBefore(b) ? a : b);
      final retryAt = oldest.add(window);
      if (retryAt.isAfter(now)) return retryAt.difference(now);
    }

    final last = attempts.reduce((a, b) => a.isAfter(b) ? a : b);
    final cooldownEnd = last.add(cooldown);
    if (cooldownEnd.isAfter(now)) return cooldownEnd.difference(now);

    return null;
  }

  Future<void> recordAttempt(String phoneNumber) async {
    final prefs = await _prefs;
    final attempts = await _attemptsFor(phoneNumber);
    final now = DateTime.now();
    final windowStart = now.subtract(window);
    final kept = attempts.where((t) => t.isAfter(windowStart)).toList()
      ..add(now);
    await prefs.setStringList(
      _key(phoneNumber),
      kept.map((t) => t.toIso8601String()).toList(),
    );
  }

  Future<List<DateTime>> _attemptsFor(String phoneNumber) async {
    final prefs = await _prefs;
    final raw = prefs.getStringList(_key(phoneNumber)) ?? const [];
    return raw.map(DateTime.parse).toList();
  }
}

/// "Please wait 45s" / "Please wait 3 min" — never both units at once.
String formatWait(Duration d) {
  if (d.inSeconds < 60) return '${d.inSeconds}s';
  final minutes = (d.inSeconds / 60).ceil();
  return '$minutes min';
}
