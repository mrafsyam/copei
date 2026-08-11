import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'loyalty_models.dart';
import 'loyalty_providers.dart';

class StampHistoryScreen extends ConsumerWidget {
  const StampHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(stampHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Stamp History')),
      body: historyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Could not load history: $error')),
        data: (transactions) {
          if (transactions.isEmpty) {
            return const Center(child: Text('No stamp activity yet.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final txn in transactions) _TransactionTile(txn: txn),
            ],
          );
        },
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.txn});

  final StampTransaction txn;

  @override
  Widget build(BuildContext context) {
    final isEarned = txn.amount > 0;
    final date = DateFormat('d MMM yyyy, h:mm a').format(txn.createdAt);
    return ListTile(
      leading: Icon(
        isEarned ? Icons.add_circle : Icons.remove_circle,
        color: isEarned ? Colors.green : Colors.red,
      ),
      title: Text(
        txn.description.isEmpty
            ? (isEarned ? 'Stamps earned' : 'Stamps redeemed')
            : txn.description,
      ),
      subtitle: Text(date),
      trailing: Text(
        '${isEarned ? '+' : ''}${txn.amount}',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: isEarned ? Colors.green : Colors.red,
        ),
      ),
    );
  }
}
