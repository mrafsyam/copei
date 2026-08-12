import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'admin_home_screen.dart';
import 'admin_login_screen.dart';
import 'admin_providers.dart';

/// Entry point for `/admin`: decides between the login screen, a loading
/// spinner, a "not authorized" message, or the dashboard, based on two
/// providers — Firebase sign-in state and the staff lookup that runs off
/// of it. Neither one alone is enough: a signed-in customer account must
/// see "not authorized", not the dashboard.
class AdminGateScreen extends ConsumerWidget {
  const AdminGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateChangesProvider).value;
    if (user == null) return const AdminLoginScreen();

    final staffInfo = ref.watch(adminStaffInfoProvider);
    return staffInfo.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => _NotAuthorizedScreen(message: error.toString()),
      data: (staff) => staff == null
          ? _NotAuthorizedScreen(message: '${user.email ?? 'This account'} is not an active staff member.')
          : AdminHomeScreen(staff: staff),
    );
  }
}

class _NotAuthorizedScreen extends ConsumerWidget {
  const _NotAuthorizedScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Not Authorized')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 16),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
