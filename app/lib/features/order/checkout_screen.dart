import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/currency.dart';
import '../../core/outlet_info.dart';
import '../../core/widgets/edge_fade_scroller.dart';
import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../cart/cart_providers.dart';
import 'customer_details.dart';
import 'pending_order.dart';

enum _PickupMode { asap, scheduled }

/// Name, phone and pickup time. "Continue to payment" sends nothing: it
/// saves the order on the phone and opens the Pay screen, where the
/// customer pays by DuitNow QR, then sends the order to Copei on
/// WhatsApp. The cart is kept until the order is sent, so it can still
/// be edited.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.now});

  /// For tests; defaults to the current time.
  final DateTime Function()? now;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey();
  final _phoneKey = GlobalKey();
  final _pickupKey = GlobalKey();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();

  _PickupMode _pickupMode = _PickupMode.asap;
  DateTime? _slot;
  bool _submitted = false;
  bool _isPlacingOrder = false;
  String? _pickupError;
  String? _cartError;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    // While Copei is closed, ASAP isn't possible: default to a later time.
    if (!OutletInfo.isOpen(_now)) _pickupMode = _PickupMode.scheduled;
    _phoneFocus.addListener(_tidyPhone);
    _prefillDetails();
  }

  /// Fills in the name and phone from the customer's last order.
  Future<void> _prefillDetails() async {
    final details = await CustomerDetails.load();
    if (details == null || !mounted) return;
    if (_nameController.text.isEmpty) _nameController.text = details.name;
    if (_phoneController.text.isEmpty) _phoneController.text = details.phone;
  }

  /// Shows the phone number in the usual 012-345 6789 form once the
  /// customer leaves the field, if it's a valid number.
  void _tidyPhone() {
    if (_phoneFocus.hasFocus) return;
    final local = MalaysianPhone.normalize(_phoneController.text);
    if (local != null) _phoneController.text = MalaysianPhone.format(local);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final l10n = AppLocalizations.of(context)!;
    return (value ?? '').trim().isEmpty ? l10n.checkoutErrorName : null;
  }

  String? _validatePhone(String? value) {
    final l10n = AppLocalizations.of(context)!;
    final text = (value ?? '').trim();
    if (text.isEmpty) return l10n.checkoutErrorPhone;
    if (MalaysianPhone.normalize(text) == null) return l10n.checkoutErrorPhoneInvalid;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cartLines = ref.watch(cartControllerProvider);
    final total = ref.watch(cartSubtotalProvider);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final now = _now;
    final isOpen = OutletInfo.isOpen(now);
    final slots = OutletInfo.pickupSlots(now);
    // Drop a picked time that has since passed.
    if (_slot != null && !slots.contains(_slot)) _slot = null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkoutTitle)),
      body: Form(
        key: _formKey,
        autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_cartError != null) ...[
              _ErrorBanner(message: _cartError!),
              const SizedBox(height: 12),
            ],
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(icon: Icons.person_outline, title: l10n.checkoutYourDetails),
                  Text(l10n.checkoutDetailsNote, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: _nameKey,
                    controller: _nameController,
                    focusNode: _nameFocus,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: InputDecoration(labelText: l10n.commonName),
                    validator: _validateName,
                    onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: _phoneKey,
                    controller: _phoneController,
                    focusNode: _phoneFocus,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+\- ]'))],
                    decoration: InputDecoration(
                      labelText: l10n.checkoutPhoneLabel,
                      hintText: l10n.checkoutPhoneHint,
                    ),
                    validator: _validatePhone,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              key: _pickupKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(icon: Icons.schedule, title: l10n.checkoutPickupTime),
                  if (!isOpen)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        l10n.checkoutClosedNow,
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  RadioGroup<_PickupMode>(
                    groupValue: _pickupMode,
                    onChanged: (mode) => setState(() {
                      _pickupMode = mode ?? _pickupMode;
                      _pickupError = null;
                    }),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          enabled: isOpen,
                          leading: Radio<_PickupMode>(value: _PickupMode.asap, enabled: isOpen),
                          title: Text(l10n.checkoutAsap),
                          subtitle: Text(l10n.checkoutAsapNote),
                          onTap: () => setState(() {
                            _pickupMode = _PickupMode.asap;
                            _pickupError = null;
                          }),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Radio<_PickupMode>(value: _PickupMode.scheduled),
                          title: Text(l10n.checkoutScheduleForLater),
                          onTap: () => setState(() {
                            _pickupMode = _PickupMode.scheduled;
                            _pickupError = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  if (_pickupMode == _PickupMode.scheduled) ...[
                    const SizedBox(height: 4),
                    if (slots.isEmpty)
                      Text(l10n.checkoutNoSlotsLeft, style: theme.textTheme.bodyMedium)
                    else ...[
                      Text(l10n.checkoutPickSlot, style: theme.textTheme.labelLarge),
                      const SizedBox(height: 8),
                      EdgeFadeScroller(
                        padding: EdgeInsets.zero,
                        children: [
                          for (final slot in slots)
                            ChoiceChip(
                              label: Text(DateFormat('h:mm a').format(slot)),
                              selected: slot == _slot,
                              onSelected: (_) => setState(() {
                                _slot = slot;
                                _pickupError = null;
                              }),
                            ),
                        ],
                      ),
                    ],
                  ],
                  if (_pickupError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _pickupError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(l10n.checkoutOutletHours(l10n.outletHours), style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(icon: Icons.receipt_long, title: l10n.checkoutOrderSummary),
                  for (final line in cartLines)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${line.quantity}x ${line.title}'),
                                if (line.addOnLabel != null)
                                  Text(
                                    line.addOnLabel!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.inkSoft,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(formatMyr(line.lineTotal)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Pinned, so the button and the total are always on screen.
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.outline)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(l10n.commonTotal, style: theme.textTheme.titleMedium),
                  const Spacer(),
                  Text(
                    formatMyr(total),
                    style: theme.textTheme.headlineMedium?.copyWith(fontSize: 20),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(l10n.checkoutPayNext, style: theme.textTheme.bodySmall),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _isPlacingOrder ? null : _continueToPayment,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(l10n.checkoutPlaceOrder),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Scrolls to [key]'s widget and, for a field, puts the cursor in it.
  void _reveal(GlobalKey key, [FocusNode? focus]) {
    final target = key.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        alignment: 0.1,
      );
    }
    focus?.requestFocus();
  }

  Future<void> _continueToPayment() async {
    final l10n = AppLocalizations.of(context)!;
    final cartLines = ref.read(cartControllerProvider);
    setState(() {
      _submitted = true;
      _cartError = cartLines.isEmpty ? l10n.checkoutErrorEmptyCart : null;
      _pickupError = _pickupMode == _PickupMode.scheduled && _slot == null
          ? l10n.checkoutErrorPickTime
          : null;
    });
    final detailsValid = _formKey.currentState!.validate();

    if (_cartError != null) return;
    if (_validateName(_nameController.text) != null) return _reveal(_nameKey, _nameFocus);
    if (_validatePhone(_phoneController.text) != null) return _reveal(_phoneKey, _phoneFocus);
    if (_pickupError != null) return _reveal(_pickupKey);
    if (!detailsValid) return;

    setState(() => _isPlacingOrder = true);
    final name = _nameController.text.trim();
    final phone = MalaysianPhone.format(MalaysianPhone.normalize(_phoneController.text)!);
    final pickup = _pickupMode == _PickupMode.asap
        ? 'ASAP'
        : DateFormat('h:mm a').format(_slot!);
    final order = PendingOrder(
      lines: cartLines.map(OrderLine.fromCartLine).toList(),
      cartLines: cartLines,
      name: name,
      phone: phone,
      pickup: pickup,
      placedAt: _now,
    );
    await CustomerDetails(name: name, phone: phone).save();
    await ref.read(pendingOrderProvider.notifier).save(order);
    if (!mounted) return;
    setState(() => _isPlacingOrder = false);
    context.go('/pay');
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A Material (not a decorated Container), so the pickup ListTiles
    // inside can paint their ink splashes.
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}
