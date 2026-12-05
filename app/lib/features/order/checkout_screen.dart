import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/currency.dart';
import '../../core/outlet_info.dart';
import '../../core/phone.dart';
import '../../core/pickup_slots.dart';
import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../cart/cart_providers.dart';
import 'pending_order.dart';

/// What goes in the WhatsApp message for an ASAP pickup.
const asapPickupText = 'ASAP (about 10 min)';

/// Name, phone and pickup time. "Continue to payment" sends nothing: it
/// saves the order on the phone and opens the Pay screen, where the
/// customer pays by DuitNow QR and then sends the order on WhatsApp.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.now});

  /// For tests; defaults to the current time.
  final DateTime Function()? now;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _pickupKey = GlobalKey();

  /// null = ASAP. Otherwise one of [pickupSlots].
  DateTime? _pickupSlot;
  bool _pickupChosen = false;
  bool _pickupMissing = false;
  bool _submitted = false;
  bool _isPlacingOrder = false;
  String? _errorMessage;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    // While Copei is open, ASAP is the obvious choice. While closed the
    // customer has to pick a time.
    _pickupChosen = OutletInfo.isOpenAt(_now.hour);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartLines = ref.watch(cartControllerProvider);
    final total = ref.watch(cartSubtotalProvider);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final now = _now;
    final isOpen = OutletInfo.isOpenAt(now.hour);
    final slots = pickupSlots(now);
    // A chosen slot can fall into the past while the page is open.
    if (_pickupSlot != null && !slots.contains(_pickupSlot)) {
      _pickupSlot = null;
      _pickupChosen = isOpen;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkoutTitle)),
      body: Form(
        key: _formKey,
        autovalidateMode: _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(icon: Icons.person_outline, title: l10n.checkoutYourDetails),
                  TextFormField(
                    controller: _nameController,
                    focusNode: _nameFocus,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    decoration: InputDecoration(labelText: l10n.checkoutNameRequired),
                    validator: (value) =>
                        (value ?? '').trim().isEmpty ? l10n.checkoutErrorName : null,
                    onFieldSubmitted: (_) => _phoneFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    focusNode: _phoneFocus,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    decoration: InputDecoration(
                      labelText: l10n.checkoutPhoneRequired,
                      hintText: l10n.checkoutPhoneHint,
                      helperText: l10n.checkoutPhoneHelper,
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) return l10n.checkoutErrorPhoneEmpty;
                      if (!MalaysianPhone.isValid(value!)) return l10n.checkoutErrorPhoneInvalid;
                      return null;
                    },
                    onFieldSubmitted: (_) {
                      // Tidy what they typed into 012-345 6789.
                      final formatted = MalaysianPhone.format(_phoneController.text);
                      if (formatted != null) _phoneController.text = formatted;
                    },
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
                  SectionHeader(icon: Icons.schedule, title: l10n.checkoutPickupTimeRequired),
                  if (!isOpen)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        l10n.checkoutClosedNow,
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  // Only times Copei can actually make: ASAP while open, and
                  // every half hour from now until closing. Nothing past or
                  // closed can be picked.
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (isOpen)
                        ChoiceChip(
                          label: Text(l10n.checkoutAsap),
                          selected: _pickupChosen && _pickupSlot == null,
                          showCheckmark: false,
                          onSelected: (_) => _choosePickup(null),
                        ),
                      for (final slot in slots)
                        ChoiceChip(
                          label: Text(_slotLabel(context, slot, now)),
                          selected: _pickupChosen && _pickupSlot == slot,
                          showCheckmark: false,
                          onSelected: (_) => _choosePickup(slot),
                        ),
                    ],
                  ),
                  if (_pickupMissing)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.checkoutErrorPickTime,
                        style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.w600),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Text(l10n.checkoutTimeConfirmNote, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 2),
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
                child: Text(l10n.checkoutContinueToPayment),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "9:30 PM", or "12:30 AM (Sat)" for times after midnight, so a late
  /// pickup can't be mistaken for one earlier today.
  String _slotLabel(BuildContext context, DateTime slot, DateTime now) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Newer locale data puts a narrow no-break space before AM/PM; use a
    // plain one so the label matches everywhere else.
    final time = DateFormat.jm(locale).format(slot).replaceAll('\u202f', ' ');
    final sameDay = slot.year == now.year && slot.month == now.month && slot.day == now.day;
    return sameDay ? time : '$time (${DateFormat.E(locale).format(slot)})';
  }

  void _choosePickup(DateTime? slot) {
    setState(() {
      _pickupSlot = slot;
      _pickupChosen = true;
      _pickupMissing = false;
    });
  }

  /// The pickup as written in the WhatsApp message: always English, with
  /// the day so the owner can't misread a time after midnight.
  String get _pickupValue {
    final slot = _pickupSlot;
    if (slot == null) return asapPickupText;
    return DateFormat('h:mm a, EEE d MMM', 'en').format(slot);
  }

  Future<void> _continueToPayment() async {
    final l10n = AppLocalizations.of(context)!;
    final cartLines = ref.read(cartControllerProvider);
    setState(() {
      _errorMessage = null;
      _submitted = true;
      _pickupMissing = !_pickupChosen;
    });

    if (cartLines.isEmpty) {
      setState(() => _errorMessage = l10n.checkoutErrorEmptyCart);
      return;
    }
    final formValid = _formKey.currentState!.validate();
    if (!formValid) {
      // Take them to the first field that needs fixing.
      if (_nameController.text.trim().isEmpty) {
        _nameFocus.requestFocus();
      } else {
        _phoneFocus.requestFocus();
      }
      return;
    }
    if (!_pickupChosen) {
      final pickupContext = _pickupKey.currentContext;
      if (pickupContext != null) {
        Scrollable.ensureVisible(pickupContext, duration: const Duration(milliseconds: 250));
      }
      return;
    }

    final existing = ref.read(pendingOrderProvider).value;
    if (existing != null && existing.isPaid && !existing.isSent) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.checkoutReplaceTitle),
          content: Text(l10n.checkoutReplaceBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.payNewOrderKeep),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.checkoutReplaceConfirm),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }

    setState(() => _isPlacingOrder = true);
    final phone = MalaysianPhone.format(_phoneController.text)!;
    final order = PendingOrder(
      lines: cartLines.map(OrderLine.fromCartLine).toList(),
      name: _nameController.text.trim(),
      phone: phone,
      pickup: _pickupValue,
      // The real clock, not [CheckoutScreen.now]: this decides when the
      // saved order expires.
      placedAt: DateTime.now(),
      cartLines: cartLines,
    );
    await ref.read(pendingOrderProvider.notifier).save(order);
    // The cart stays until the order is sent, so "Edit order" can bring
    // it back.
    if (!mounted) return;
    context.go('/pay');
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A Material (not a decorated Container), so ink splashes inside can
    // paint.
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
