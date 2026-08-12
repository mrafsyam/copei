import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/auth_providers.dart';
import 'admin_models.dart';
import 'admin_providers.dart';

class AdminMenuManagementScreen extends ConsumerWidget {
  const AdminMenuManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(adminMenuItemsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(adminMenuItemsProvider),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openEditor(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Failed to load menu: $error')),
        data: (list) => ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = list[index];
            return ListTile(
              title: Text(item.name),
              subtitle: Text(
                '${item.category} · '
                '${item.priceIced != null ? 'Iced RM${item.priceIced!.toStringAsFixed(2)}' : ''}'
                '${item.priceIced != null && item.priceHot != null ? ' · ' : ''}'
                '${item.priceHot != null ? 'Hot RM${item.priceHot!.toStringAsFixed(2)}' : ''}'
                '${item.available ? '' : ' · UNAVAILABLE'}',
              ),
              onTap: () => _openEditor(context, ref, item),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref,
    AdminMenuItem? existing,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _MenuItemEditorDialog(existing: existing),
    );
  }
}

class _MenuItemEditorDialog extends ConsumerStatefulWidget {
  const _MenuItemEditorDialog({required this.existing});

  final AdminMenuItem? existing;

  @override
  ConsumerState<_MenuItemEditorDialog> createState() => _MenuItemEditorDialogState();
}

class _MenuItemEditorDialogState extends ConsumerState<_MenuItemEditorDialog> {
  late final _nameController = TextEditingController(text: widget.existing?.name ?? '');
  late final _categoryController = TextEditingController(text: widget.existing?.category ?? '');
  late final _descriptionController = TextEditingController(text: widget.existing?.description ?? '');
  late final _priceIcedController = TextEditingController(
    text: widget.existing?.priceIced?.toString() ?? '',
  );
  late final _priceHotController = TextEditingController(
    text: widget.existing?.priceHot?.toString() ?? '',
  );
  late final _badgeController = TextEditingController(text: widget.existing?.badge ?? '');
  late final _sortOrderController = TextEditingController(
    text: (widget.existing?.sortOrder ?? 0).toString(),
  );
  late bool _available = widget.existing?.available ?? true;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _descriptionController.dispose();
    _priceIcedController.dispose();
    _priceHotController.dispose();
    _badgeController.dispose();
    _sortOrderController.dispose();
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
      await ref.read(apiClientProvider).upsertMenuItem(
            staffEmail: staff.email,
            itemId: widget.existing?.itemId,
            category: _categoryController.text.trim(),
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            priceIced: double.tryParse(_priceIcedController.text.trim()),
            priceHot: double.tryParse(_priceHotController.text.trim()),
            badge: _badgeController.text.trim().isEmpty ? null : _badgeController.text.trim(),
            available: _available,
            sortOrder: int.tryParse(_sortOrderController.text.trim()) ?? 0,
          );
      ref.invalidate(adminMenuItemsProvider);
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
      title: Text(widget.existing == null ? 'New Menu Item' : 'Edit Menu Item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: _categoryController,
              decoration: const InputDecoration(labelText: 'Category'),
            ),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceIcedController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Iced price (RM)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _priceHotController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Hot price (RM)'),
                  ),
                ),
              ],
            ),
            TextField(
              controller: _badgeController,
              decoration: const InputDecoration(labelText: 'Badge (optional, e.g. "New")'),
            ),
            TextField(
              controller: _sortOrderController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sort order'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available'),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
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
