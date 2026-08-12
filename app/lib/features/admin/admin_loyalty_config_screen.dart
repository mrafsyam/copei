import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/auth_providers.dart';
import 'admin_models.dart';
import 'admin_providers.dart';

class AdminLoyaltyConfigScreen extends ConsumerWidget {
  const AdminLoyaltyConfigScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Loyalty & Rewards'),
          bottom: const TabBar(
            tabs: [Tab(text: 'Config'), Tab(text: 'Rewards Catalog')],
          ),
        ),
        body: const TabBarView(
          children: [_ConfigTab(), _RewardsTab()],
        ),
      ),
    );
  }
}

class _ConfigTab extends ConsumerWidget {
  const _ConfigTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(adminLoyaltyConfigProvider);
    return config.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(child: Text('Failed to load config: $error')),
      data: (list) => ListView.separated(
        itemCount: list.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final entry = list[index];
          return ListTile(
            title: Text(entry.key),
            subtitle: Text('${entry.description}\nCurrent value: ${entry.value}'),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => _ConfigEditorDialog(entry: entry),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ConfigEditorDialog extends ConsumerStatefulWidget {
  const _ConfigEditorDialog({required this.entry});

  final LoyaltyConfigEntry entry;

  @override
  ConsumerState<_ConfigEditorDialog> createState() => _ConfigEditorDialogState();
}

class _ConfigEditorDialogState extends ConsumerState<_ConfigEditorDialog> {
  late final _valueController = TextEditingController(text: widget.entry.value);
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _valueController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final staff = ref.read(adminStaffInfoProvider).value;
    if (staff == null) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).updateLoyaltyConfig(
            staffEmail: staff.email,
            key: widget.entry.key,
            value: _valueController.text.trim(),
          );
      ref.invalidate(adminLoyaltyConfigProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.entry.key),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _valueController,
            decoration: const InputDecoration(labelText: 'Value'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ],
    );
  }
}

class _RewardsTab extends ConsumerWidget {
  const _RewardsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rewards = ref.watch(adminRewardsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog<void>(
          context: context,
          builder: (context) => const _RewardEditorDialog(existing: null),
        ),
        child: const Icon(Icons.add),
      ),
      body: rewards.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Failed to load rewards: $error')),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final reward = list[index];
            return ListTile(
              title: Text(reward.name),
              subtitle: Text(
                '${reward.stampCost} stamps · ${reward.validityDays} days validity'
                '${reward.active ? '' : ' · INACTIVE'}',
              ),
              onTap: () => showDialog<void>(
                context: context,
                builder: (context) => _RewardEditorDialog(existing: reward),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RewardEditorDialog extends ConsumerStatefulWidget {
  const _RewardEditorDialog({required this.existing});

  final AdminReward? existing;

  @override
  ConsumerState<_RewardEditorDialog> createState() => _RewardEditorDialogState();
}

class _RewardEditorDialogState extends ConsumerState<_RewardEditorDialog> {
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  late final _stampCostController = TextEditingController(
    text: (widget.existing?.stampCost ?? 0).toString(),
  );
  late final _eligibleItemsController = TextEditingController(text: widget.existing?.eligibleItems ?? '');
  late final _validityDaysController = TextEditingController(
    text: (widget.existing?.validityDays ?? 30).toString(),
  );
  late bool _active = widget.existing?.active ?? true;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _stampCostController.dispose();
    _eligibleItemsController.dispose();
    _validityDaysController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final staff = ref.read(adminStaffInfoProvider).value;
    if (staff == null) return;
    final stampCost = int.tryParse(_stampCostController.text.trim());
    if (_nameController.text.trim().isEmpty || stampCost == null) {
      setState(() => _error = 'name and a numeric stampCost are required.');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref.read(apiClientProvider).upsertReward(
            staffEmail: staff.email,
            rewardId: widget.existing?.rewardId,
            name: _nameController.text.trim(),
            stampCost: stampCost,
            eligibleItems: _eligibleItemsController.text.trim().isEmpty
                ? null
                : _eligibleItemsController.text.trim(),
            validityDays: int.tryParse(_validityDaysController.text.trim()) ?? 30,
            active: _active,
          );
      ref.invalidate(adminRewardsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New Reward' : 'Edit Reward'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: _stampCostController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Stamp cost'),
            ),
            TextField(
              controller: _eligibleItemsController,
              decoration: const InputDecoration(
                labelText: 'Eligible items (optional, comma-separated itemIds)',
              ),
            ),
            TextField(
              controller: _validityDaysController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Validity (days)'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Save'),
        ),
      ],
    );
  }
}
