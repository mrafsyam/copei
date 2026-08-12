import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';

/// Phase 6 FCM registration: requests notification permission and stores
/// the resulting device token against the signed-in member
/// (`registerDeviceToken`), so a real push send would have somewhere to
/// go. This is the "register device tokens for logged-in users" half of
/// Phase 6 — it does not itself receive or display an OS push, and
/// nothing on the backend sends one yet (see
/// backend/apps_script/README.md's "Notifications" section for why).
///
/// Deliberately non-fatal, same pattern as `Firebase.initializeApp()` in
/// main.dart: this is unverifiable without a real Firebase project
/// (`setup-instructions/02`) and, on Flutter Web specifically, also needs
/// a `firebase-messaging-sw.js` service worker that isn't set up in this
/// scaffold. Any failure here (permission denied, no Firebase config, no
/// service worker) is caught and ignored — signing in and ordering must
/// keep working regardless.
///
/// Watched from [HomeShell] so it fires once per sign-in without any
/// screen needing to care about its result.
final pushRegistrationProvider = FutureProvider.autoDispose<void>((ref) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return;
  try {
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      return;
    }
    final token = await messaging.getToken();
    if (token == null) return;
    await ref
        .read(apiClientProvider)
        .registerDeviceToken(memberId: user.uid, fcmToken: token);
  } catch (error, stackTrace) {
    debugPrint('FCM registration skipped (expected until setup-instructions/02 '
        'is done, or on platforms without a service worker): $error\n$stackTrace');
  }
});
