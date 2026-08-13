import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../auth/auth_providers.dart';
import 'loyalty_models.dart';
import 'loyalty_providers.dart';

class RewardsCatalogScreen extends ConsumerWidget {
  const RewardsCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewardsAsync = ref.watch(rewardsProvider);
    final profileAsync = ref.watch(memberProfileProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.rewardsTitle)),
      body: rewardsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text(l10n.rewardsLoadError(error.toString()))),
        data: (rewards) {
          if (rewards.isEmpty) {
            return EmptyState(
              icon: Icons.card_giftcard,
              title: l10n.rewardsEmptyTitle,
              subtitle: l10n.rewardsEmptySubtitle,
            );
          }
          final balance = profileAsync.value?.stampBalance ?? 0;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final reward in rewards)
                _RewardTile(reward: reward, stampBalance: balance),
            ],
          );
        },
      ),
    );
  }
}

class _RewardTile extends ConsumerStatefulWidget {
  const _RewardTile({required this.reward, required this.stampBalance});

  final Reward reward;
  final int stampBalance;

  @override
  ConsumerState<_RewardTile> createState() => _RewardTileState();
}

class _RewardTileState extends ConsumerState<_RewardTile> {
  bool _isRedeeming = false;

  @override
  Widget build(BuildContext context) {
    final canAfford = widget.stampBalance >= widget.reward.stampCost;
    final l10n = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: canAfford ? AppColors.amberDark : AppColors.outline,
          width: canAfford ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: AppColors.heroGradient),
            ),
            child: const Icon(Icons.card_giftcard, color: AppColors.ink),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.reward.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.local_cafe, size: 14, color: AppColors.roast),
                    const SizedBox(width: 4),
                    Text(
                      l10n.stampsCount(widget.reward.stampCost),
                      style: const TextStyle(
                        color: AppColors.roast,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: canAfford && !_isRedeeming ? _redeem : null,
            child: _isRedeeming
                ? const SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.redeem),
          ),
        ],
      ),
    );
  }

  Future<void> _redeem() async {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) return;
    setState(() => _isRedeeming = true);
    try {
      final result = await ref
          .read(apiClientProvider)
          .redeemReward(memberId: user.uid, rewardId: widget.reward.rewardId);
      ref.invalidate(memberProfileProvider);
      ref.invalidate(memberVouchersProvider);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.rewardRedeemedTitle),
          content: Text(l10n.rewardRedeemedBody('${result['code']}')),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.commonNice),
            ),
          ],
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isRedeeming = false);
    }
  }
}
