import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/auth_providers.dart';
import 'admin_providers.dart';

const _notificationTypes = ['promotion', 'order_status', 'stamp_milestone', 'voucher_expiry'];

/// The admin-panel "way to create notifications" — writes directly to the
/// backend's `Notifications` sheet tab via `createNotification`. Leaving
/// `memberId` blank broadcasts to every member (targetAudience: 'all');
/// filling it in targets one member only. This is the same feed customers
/// see in the in-app notification center (Phase 6) — see
/// NotificationService_create's comment in Code.gs for why this in-app
/// feed, not OS push, is the real/testable half of "send notifications".
class AdminNotificationsScreen extends ConsumerStatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  ConsumerState<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends ConsumerState<AdminNotificationsScreen> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _memberIdController = TextEditingController();
  String _type = 'promotion';
  bool _isSending = false;
  String? _error;
  String? _successMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _memberIdController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final staff = ref.read(adminStaffInfoProvider).value;
    if (staff == null) return;
    if (_titleController.text.trim().isEmpty || _bodyController.text.trim().isEmpty) {
      setState(() => _error = 'Title and body are required.');
      return;
    }
    setState(() {
      _isSending = true;
      _error = null;
      _successMessage = null;
    });
    try {
      await ref.read(apiClientProvider).createNotification(
            staffEmail: staff.email,
            title: _titleController.text.trim(),
            body: _bodyController.text.trim(),
            type: _type,
            memberId: _memberIdController.text.trim().isEmpty
                ? null
                : _memberIdController.text.trim(),
          );
      setState(() {
        _successMessage = _memberIdController.text.trim().isEmpty
            ? 'Sent to all members.'
            : 'Sent to member ${_memberIdController.text.trim()}.';
        _titleController.clear();
        _bodyController.clear();
        _memberIdController.clear();
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send Notification')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _bodyController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Message'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: [
                for (final type in _notificationTypes)
                  DropdownMenuItem(value: type, child: Text(type)),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'promotion'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _memberIdController,
              decoration: const InputDecoration(
                labelText: 'Member ID (optional — leave blank to broadcast to everyone)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (_successMessage != null) ...[
              const SizedBox(height: 12),
              Text(_successMessage!, style: const TextStyle(color: Colors.green)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isSending ? null : _send,
              child: _isSending
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Send'),
            ),
          ],
        ),
      ),
    );
  }
}
