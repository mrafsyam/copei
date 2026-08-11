import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../auth/auth_providers.dart';
import 'loyalty_models.dart';
import 'loyalty_providers.dart';
import 'rewards_catalog_screen.dart';
import 'stamp_history_screen.dart';

class MembershipHomeScreen extends ConsumerWidget {
  const MembershipHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateChangesProvider).value;
    final profileAsync = ref.watch(memberProfileProvider);
    final vouchersAsync = ref.watch(memberVouchersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Copei Coffee Club')),
      body: user == null
          ? const Center(child: Text('Sign in to see your membership.'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        child: QrImageView(
                          data: user.uid,
                          size: 160,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Show this at the counter',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Stamp balance',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        profileAsync.when(
                          loading: () => const CircularProgressIndicator(),
                          error: (e, _) => const Text('—'),
                          data: (profile) => Text(
                            '${profile?.stampBalance ?? 0} stamps',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RewardsCatalogScreen(),
                          ),
                        ),
                        child: const Text('Redeem rewards'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StampHistoryScreen(),
                          ),
                        ),
                        child: const Text('History'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Active vouchers',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                vouchersAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Could not load vouchers: $e'),
                  data: (vouchers) {
                    final active = vouchers.where((v) => v.isUsable).toList();
                    if (active.isEmpty) {
                      return const Text('No active vouchers right now.');
                    }
                    return Column(
                      children: [
                        for (final voucher in active)
                          _VoucherTile(voucher: voucher),
                      ],
                    );
                  },
                ),
              ],
            ),
    );
  }
}

class _VoucherTile extends StatelessWidget {
  const _VoucherTile({required this.voucher});

  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    final validUntil = DateFormat('d MMM yyyy').format(voucher.validUntil);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.local_offer),
        title: Text(voucher.displayName),
        subtitle: Text('Code ${voucher.code} — valid until $validUntil'),
      ),
    );
  }
}
