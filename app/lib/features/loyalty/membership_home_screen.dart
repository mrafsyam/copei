import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../auth/auth_providers.dart';
import 'loyalty_models.dart';
import 'loyalty_providers.dart';
import 'rewards_catalog_screen.dart';
import 'stamp_history_screen.dart';
import 'stamp_progress_card.dart';

class MembershipHomeScreen extends ConsumerWidget {
  const MembershipHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateChangesProvider).value;
    final profileAsync = ref.watch(memberProfileProvider);
    final vouchersAsync = ref.watch(memberVouchersProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.copeiCoffeeClub)),
      body: user == null
          ? Center(child: Text(l10n.signInToSeeMembership))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                profileAsync.when(
                  loading: () => const StampProgressCard(stampBalance: 0),
                  error: (e, _) => const StampProgressCard(stampBalance: 0),
                  data: (profile) =>
                      StampProgressCard(stampBalance: profile?.stampBalance ?? 0),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        image: true,
                        label: l10n.a11yMembershipQrCode,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.outline),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: QrImageView(
                            data: user.uid,
                            size: 150,
                            backgroundColor: Colors.white,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: AppColors.ink,
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: AppColors.roast,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.showAtCounter,
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.card_giftcard,
                        label: l10n.redeemRewards,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RewardsCatalogScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionButton(
                        icon: Icons.history,
                        label: l10n.history,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StampHistoryScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SectionHeader(icon: Icons.local_offer, title: l10n.activeVouchers),
                vouchersAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text(l10n.vouchersLoadError(e.toString())),
                  data: (vouchers) {
                    final active = vouchers.where((v) => v.isUsable).toList();
                    if (active.isEmpty) {
                      return Text(
                        l10n.noActiveVouchers,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
                      );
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

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.roast),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoucherTile extends StatelessWidget {
  const _VoucherTile({required this.voucher});

  final Voucher voucher;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final validUntil = DateFormat('d MMM yyyy').format(voucher.validUntil);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outline),
        color: Colors.white,
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.amberPale,
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
            ),
            child: const Icon(Icons.local_offer, color: AppColors.roast),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(voucher.displayName, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    l10n.voucherCodeValidUntil(voucher.code, validUntil),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
