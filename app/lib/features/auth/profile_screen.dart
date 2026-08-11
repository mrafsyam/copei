import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../loyalty/membership_home_screen.dart';
import 'auth_providers.dart';
import 'models.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateChangesProvider).value;
    final profileAsync = ref.watch(memberProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Not signed in.'))
          : profileAsync.when(
              data: (profile) => _ProfileBody(user: user, profile: profile),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) =>
                  Center(child: Text('Could not load profile: $error')),
            ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.user, required this.profile});

  final User user;
  final MemberProfile? profile;

  @override
  Widget build(BuildContext context) {
    final name = (profile?.name.isNotEmpty ?? false)
        ? profile!.name
        : (user.displayName ?? '—');
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.card_giftcard),
            title: const Text('Copei Coffee Club'),
            subtitle: Text('${profile?.stampBalance ?? 0} stamps · vouchers · redeem rewards'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MembershipHomeScreen(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _ProfileField(label: 'Name', value: name),
        _ProfileField(label: 'Email', value: user.email ?? profile?.email ?? '—'),
        _ProfileField(
          label: 'Phone',
          value: user.phoneNumber ?? profile?.phone ?? '—',
        ),
        _ProfileField(label: 'Date of birth', value: profile?.dob ?? 'Not set'),
        _ProfileField(
          label: 'Preferred outlet',
          value: profile?.preferredOutletId ?? 'Not set',
        ),
        _ProfileField(
          label: 'Stamp balance',
          value: '${profile?.stampBalance ?? 0} stamps',
        ),
        const SizedBox(height: 24),
        Text('Saved payment methods', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text(
          "You'll choose a payment method (card, FPX, e-wallet) on HitPay's "
          "checkout page each time — cards aren't saved for reuse yet.",
        ),
      ],
    );
  }
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          Text(value, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}
