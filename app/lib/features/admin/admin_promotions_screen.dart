import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../auth/auth_providers.dart';
import 'admin_providers.dart';

/// Issue a promo voucher to a single member. Deliberately member-targeted
/// only, not a broadcast/campaign code — see
/// VoucherService_issuePromoVoucher's comment in Code.gs for why (the
/// Vouchers schema tracks one voucher per owner; a shared code redeemable
/// by many members would need a redemption-tracking table this app
/// doesn't have).
class AdminPromotionsScreen extends ConsumerStatefulWidget {
  const AdminPromotionsScreen({super.key});

  @override
  ConsumerState<AdminPromotionsScreen> createState() => _AdminPromotionsScreenState();
}

class _AdminPromotionsScreenState extends ConsumerState<AdminPromotionsScreen> {
  final _memberIdController = TextEditingController();
  final _eligibleItemsController = TextEditingController();
  final _validityDaysController = TextEditingController(text: '30');
  String _type = 'promo';
  bool _isSaving = false;
  String? _error;
  Map<String, dynamic>? _lastIssued;

  @override
  void dispose() {
    _memberIdController.dispose();
    _eligibleItemsController.dispose();
    _validityDaysController.dispose();
    super.dispose();
  }

  Future<void> _issue() async {
    final staff = ref.read(adminStaffInfoProvider).value;
    if (staff == null) return;
    if (_memberIdController.text.trim().isEmpty) {
      setState(() => _error = 'memberId is required.');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final result = await ref.read(apiClientProvider).issuePromoVoucher(
            staffEmail: staff.email,
            memberId: _memberIdController.text.trim(),
            type: _type,
            eligibleItems: _eligibleItemsController.text.trim().isEmpty
                ? null
                : _eligibleItemsController.text.trim(),
            validityDays: int.tryParse(_validityDaysController.text.trim()),
          );
      setState(() => _lastIssued = result);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Promotions')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Issue a promo voucher to one member by their member ID. '
              'To find a member ID, ask them for the code shown on their '
              'membership home screen, or check the Members sheet tab.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _memberIdController,
              decoration: const InputDecoration(labelText: 'Member ID'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Voucher type'),
              items: const [
                DropdownMenuItem(value: 'promo', child: Text('Promo (percentage/flat, staff-defined)')),
                DropdownMenuItem(value: 'buy1free1', child: Text('Buy 1 Free 1')),
              ],
              onChanged: (v) => setState(() => _type = v ?? 'promo'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _eligibleItemsController,
              decoration: const InputDecoration(
                labelText: 'Eligible items (optional, comma-separated itemIds)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _validityDaysController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Validity (days)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (_lastIssued != null) ...[
              const SizedBox(height: 12),
              Text(
                'Issued voucher code: ${_lastIssued!['code']}, valid until ${_lastIssued!['validUntil']}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _isSaving ? null : _issue,
              child: _isSaving
                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Issue voucher'),
            ),
          ],
        ),
      ),
    );
  }
}
