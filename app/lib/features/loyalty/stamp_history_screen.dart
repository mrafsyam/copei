import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'loyalty_models.dart';
import 'loyalty_providers.dart';

class StampHistoryScreen extends ConsumerWidget {
  const StampHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(stampHistoryProvider);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.stampHistoryTitle)),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text(l10n.stampHistoryLoadError(error.toString()))),
        data: (transactions) {
          if (transactions.isEmpty) {
            return EmptyState(
              icon: Icons.history,
              title: l10n.stampHistoryEmptyTitle,
              subtitle: l10n.stampHistoryEmptySubtitle,
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: transactions.length,
            itemBuilder: (context, index) => _TransactionTile(
              txn: transactions[index],
              isFirst: index == 0,
              isLast: index == transactions.length - 1,
            ),
          );
        },
      ),
    );
  }
}

/// A vertical timeline row: a dot + connecting line on the left, content
/// on the right — reads as a running ledger rather than a flat list.
class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.txn,
    required this.isFirst,
    required this.isLast,
  });

  final StampTransaction txn;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEarned = txn.amount > 0;
    final color = isEarned ? AppColors.success : AppColors.error;
    final date = DateFormat('d MMM yyyy, h:mm a').format(txn.createdAt);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 2,
                height: 8,
                color: isFirst ? Colors.transparent : AppColors.outline,
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isEarned ? AppColors.successBg : AppColors.errorBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isEarned ? Icons.add : Icons.remove,
                  size: 16,
                  color: color,
                ),
              ),
              Expanded(
                child: Container(
                  width: 2,
                  color: isLast ? Colors.transparent : AppColors.outline,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20, top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          txn.description.isEmpty
                              ? (isEarned ? l10n.stampsEarned : l10n.stampsRedeemed)
                              : txn.description,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          date,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isEarned ? '+' : ''}${txn.amount}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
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
