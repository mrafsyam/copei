import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/outlet_info.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/section_header.dart';
import '../../theme/app_colors.dart';
import '../auth/auth_providers.dart';
import '../auth/member_registration_service.dart';
import '../auth/sign_in_chooser_screen.dart';
import '../cart/cart_models.dart';
import '../cart/cart_providers.dart';
import '../loyalty/loyalty_models.dart';
import '../loyalty/loyalty_providers.dart';

enum _PickupMode { asap, scheduled }

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _guestNameController = TextEditingController();
  final _guestPhoneController = TextEditingController();
  _PickupMode _pickupMode = _PickupMode.asap;
  TimeOfDay? _scheduledTime;
  bool _isPlacingOrder = false;
  String? _errorMessage;
  Voucher? _selectedVoucher;

  @override
  void dispose() {
    _guestNameController.dispose();
    _guestPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateChangesProvider).value;
    final cartLines = ref.watch(cartControllerProvider);
    final subtotal = ref.watch(cartSubtotalProvider);
    final estimatedDiscount = _estimateDiscount(cartLines, _selectedVoucher);
    final estimatedTotal = (subtotal - estimatedDiscount).clamp(0, double.infinity);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (user == null) _buildSignInNudge(context),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  icon: user == null ? Icons.person_outline : Icons.verified_user,
                  title: user == null ? 'Your details' : 'Signed in',
                ),
                if (user == null) _buildGuestFields() else _buildMemberInfo(user),
              ],
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: 14),
            _buildVoucherSelector(context, ref),
          ],
          const SizedBox(height: 14),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(icon: Icons.schedule, title: 'Pickup time'),
                RadioListTile<_PickupMode>(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ASAP'),
                  value: _PickupMode.asap,
                  groupValue: _pickupMode,
                  activeColor: AppColors.amberDark,
                  onChanged: (mode) => setState(() => _pickupMode = mode!),
                ),
                RadioListTile<_PickupMode>(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _scheduledTime == null
                        ? 'Schedule for later'
                        : 'Pickup at ${_scheduledTime!.format(context)}',
                  ),
                  value: _PickupMode.scheduled,
                  groupValue: _pickupMode,
                  activeColor: AppColors.amberDark,
                  onChanged: (mode) async {
                    final picked = await _pickScheduledTime(context);
                    if (picked != null) {
                      setState(() {
                        _pickupMode = _PickupMode.scheduled;
                        _scheduledTime = picked;
                      });
                    }
                  },
                ),
                Text(
                  'Outlet hours: ${OutletInfo.hoursDisplay}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(icon: Icons.receipt_long, title: 'Order summary'),
                for (final line in cartLines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text('${line.quantity}× ${line.name} (${line.variant})')),
                        Text('RM${line.lineTotal.toStringAsFixed(2)}'),
                      ],
                    ),
                  ),
                if (estimatedDiscount > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Voucher discount',
                            style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '-RM${estimatedDiscount.toStringAsFixed(2)}',
                          style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                const Divider(),
                Row(
                  children: [
                    Text('Total', style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      'RM${estimatedTotal.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20),
                    ),
                  ],
                ),
                if (estimatedDiscount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Final discount is confirmed by the server when you place the order.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isPlacingOrder ? null : _placeOrder,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            child: _isPlacingOrder
                ? const ButtonSpinner()
                : const Text('Place order'),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildSignInNudge(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.amberLight, AppColors.amber],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.stars, color: AppColors.ink),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Sign in to earn stamp points on this order',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SignInChooserScreen()),
            ),
            child: const Text('Sign in'),
          ),
        ],
      ),
    );
  }

  Widget _buildGuestFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _guestNameController,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _guestPhoneController,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Phone number',
            hintText: '+60123456789',
          ),
        ),
      ],
    );
  }

  Widget _buildMemberInfo(User user) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.check_circle, color: AppColors.success),
      title: Text(user.displayName ?? user.email ?? user.phoneNumber ?? 'Member'),
      subtitle: const Text("You'll earn Copei Stamp points on this order."),
    );
  }

  Widget _buildVoucherSelector(BuildContext context, WidgetRef ref) {
    final vouchersAsync = ref.watch(usableVouchersProvider);
    return vouchersAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => const SizedBox.shrink(),
      data: (vouchers) {
        if (vouchers.isEmpty) return const SizedBox.shrink();
        return _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(icon: Icons.local_offer, title: 'Apply a voucher'),
              DropdownButton<Voucher?>(
                isExpanded: true,
                value: _selectedVoucher,
                hint: const Text('None'),
                underline: const SizedBox.shrink(),
                items: [
                  const DropdownMenuItem<Voucher?>(value: null, child: Text('None')),
                  for (final voucher in vouchers)
                    DropdownMenuItem<Voucher?>(
                      value: voucher,
                      child: Text('${voucher.displayName} (${voucher.code})'),
                    ),
                ],
                onChanged: (voucher) => setState(() => _selectedVoucher = voucher),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Client-side preview matching the backend's cheapest-eligible-unit
  /// logic (VoucherService_applyVoucher_) — the server recomputes and
  /// enforces this authoritatively at order creation; this is only so the
  /// displayed total isn't a surprise.
  double _estimateDiscount(List<CartLine> lines, Voucher? voucher) {
    if (voucher == null || lines.isEmpty) return 0;
    final eligibleIds = voucher.eligibleItems
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final candidates = eligibleIds.isEmpty
        ? lines
        : lines.where((l) => eligibleIds.contains(l.itemId)).toList();
    if (candidates.isEmpty) return 0;
    return candidates
        .map((l) => l.unitPrice + l.addOnTotal)
        .reduce((a, b) => a < b ? a : b);
  }

  Future<TimeOfDay?> _pickScheduledTime(BuildContext context) {
    final now = TimeOfDay.now();
    return showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: now.hour, minute: now.minute),
    );
  }

  String get _pickupTimeValue {
    if (_pickupMode == _PickupMode.asap || _scheduledTime == null) {
      return 'ASAP';
    }
    final now = DateTime.now();
    final scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      _scheduledTime!.hour,
      _scheduledTime!.minute,
    );
    return DateFormat('h:mm a').format(scheduled);
  }

  Future<void> _placeOrder() async {
    final user = ref.read(authStateChangesProvider).value;
    final cartLines = ref.read(cartControllerProvider);
    setState(() => _errorMessage = null);

    if (cartLines.isEmpty) {
      setState(() => _errorMessage = 'Your cart is empty.');
      return;
    }
    if (user == null &&
        (_guestNameController.text.trim().isEmpty ||
            _guestPhoneController.text.trim().isEmpty)) {
      setState(() => _errorMessage = 'Please enter your name and phone number.');
      return;
    }
    if (_pickupMode == _PickupMode.scheduled && _scheduledTime != null) {
      final hour = _scheduledTime!.hour;
      if (hour < OutletInfo.openHour || hour >= OutletInfo.closeHour) {
        setState(
          () => _errorMessage =
              'Please pick a time within outlet hours (${OutletInfo.hoursDisplay}).',
        );
        return;
      }
    }

    setState(() => _isPlacingOrder = true);
    try {
      final apiClient = ref.read(apiClientProvider);
      final guestPhone = _guestPhoneController.text.trim();
      final result = await apiClient.createOrder(
        items: cartLines.map((l) => l.toOrderLineJson()).toList(),
        memberId: user?.uid,
        guestName: user == null ? _guestNameController.text.trim() : null,
        guestPhone: user == null ? guestPhone : null,
        pickupTime: _pickupTimeValue,
        voucherCode: _selectedVoucher?.code,
      );
      final orderId = result['orderId'] as String;

      if (user == null) {
        // Activates the Phase 2 guest→member conversion seam: if this
        // guest signs up within the next hour, MemberRegistrationService
        // will pick this up and backfill stamps for this order.
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(pendingGuestPhoneKey, guestPhone);
      }
      if (_selectedVoucher != null) {
        ref.invalidate(memberVouchersProvider);
      }

      ref.read(cartControllerProvider.notifier).clear();
      // The order exists in the backend regardless of what happens next —
      // failing to open the payment link here doesn't lose the cart or
      // duplicate the order; the order-status screen has its own "Pay
      // now" retry that calls createPayment again.
      await _startPayment(orderId);
      if (!mounted) return;
      context.go('/order/$orderId');
    } on ApiException catch (e) {
      setState(() => _errorMessage = e.message);
    } catch (e) {
      setState(() => _errorMessage = 'Could not place order: $e');
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  Future<void> _startPayment(String orderId) async {
    try {
      final result = await ref.read(apiClientProvider).createPayment(orderId);
      final paymentUrl = result['paymentUrl'] as String?;
      if (paymentUrl == null) return;
      await launchUrl(
        Uri.parse(paymentUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Payment link creation can fail independently of order creation
      // (e.g. HITPAY_API_KEY not configured yet, pending
      // setup-instructions/01). The order still exists and is retryable
      // from the order-status screen, so this is deliberately swallowed
      // rather than blocking navigation there.
    }
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: child,
    );
  }
}
