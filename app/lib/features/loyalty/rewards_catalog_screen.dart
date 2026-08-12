import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/widgets/empty_state.dart';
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

    return Scaffold(
      appBar: AppBar(title: const Text('Redeem Rewards')),
      body: rewardsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load rewards: $error')),
        data: (rewards) {
          if (rewards.isEmpty) {
            return const EmptyState(
              icon: Icons.card_giftcard,
              title: 'No rewards available right now.',
              subtitle: 'Keep collecting stamps — new treats are on the way.',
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
                      '${widget.reward.stampCost} stamps',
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
                : const Text('Redeem'),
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
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reward redeemed!'),
          content: Text(
            'Voucher code: ${result['code']}\n'
            "It's ready to apply at checkout.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Nice!'),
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
