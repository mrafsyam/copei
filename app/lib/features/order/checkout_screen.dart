import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/currency.dart';
import '../../core/outlet_info.dart';
import '../../core/widgets/section_header.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../cart/cart_providers.dart';
import 'pending_order.dart';

enum _PickupMode { asap, scheduled }

/// Name, phone and pickup time. Place order sends nothing: it saves the
/// order on the phone and opens the Pay screen, where the customer pays by
/// DuitNow QR and sends the order to Copei on WhatsApp.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key, this.now});

  /// For tests; defaults to the current time.
  final DateTime Function()? now;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  _PickupMode _pickupMode = _PickupMode.asap;
  TimeOfDay? _scheduledTime;
  bool _isPlacingOrder = false;
  String? _errorMessage;

  DateTime get _now => (widget.now ?? DateTime.now)();
  bool get _isOpenNow => OutletInfo.isOpenAt(_now.hour);

  @override
  void initState() {
    super.initState();
    // While Copei is closed, ASAP isn't possible: default to a later time.
    if (!_isOpenNow) _pickupMode = _PickupMode.scheduled;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartLines = ref.watch(cartControllerProvider);
    final total = ref.watch(cartSubtotalProvider);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkoutTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  icon: Icons.person_outline,
                  title: l10n.checkoutYourDetails,
                ),
                TextField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  decoration: InputDecoration(labelText: l10n.commonName),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  decoration: InputDecoration(
                    labelText: l10n.checkoutPhoneLabel,
                    hintText: l10n.checkoutPhoneHint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  icon: Icons.schedule,
                  title: l10n.checkoutPickupTime,
                ),
                if (!_isOpenNow)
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
                // Plain ListTiles with a Radio, not RadioListTiles: a
                // RadioListTile only reacts when its value changes, so an
                // already-selected "Schedule for later" (the default while
                // Copei is closed) couldn't open the time picker.
                RadioGroup<_PickupMode>(
                  groupValue: _pickupMode,
                  onChanged: (mode) {
                    if (mode == _PickupMode.asap) {
                      setState(() => _pickupMode = _PickupMode.asap);
                    } else {
                      _chooseScheduledTime();
                    }
                  },
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        enabled: _isOpenNow,
                        leading: Radio<_PickupMode>(
                          value: _PickupMode.asap,
                          enabled: _isOpenNow,
                          activeColor: AppColors.amberDark,
                        ),
                        title: Text(l10n.checkoutAsap),
                        onTap: () =>
                            setState(() => _pickupMode = _PickupMode.asap),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Radio<_PickupMode>(
                          value: _PickupMode.scheduled,
                          activeColor: AppColors.amberDark,
                        ),
                        title: Text(
                          _scheduledTime == null
                              ? l10n.checkoutScheduleForLater
                              : l10n.checkoutPickupAt(
                                  _scheduledTime!.format(context),
                                ),
                        ),
                        trailing: Icon(
                          _scheduledTime == null
                              ? Icons.schedule
                              : Icons.edit_outlined,
                          color: AppColors.inkSoft,
                          semanticLabel: _scheduledTime == null
                              ? null
                              : l10n.checkoutChangeTime,
                        ),
                        onTap: _chooseScheduledTime,
                      ),
                    ],
                  ),
                ),
                Text(
                  l10n.checkoutOutletHours(l10n.outletHours),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  icon: Icons.receipt_long,
                  title: l10n.checkoutOrderSummary,
                ),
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
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
      // Pinned, so Place order and the total are always on screen.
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
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.checkoutPayNext,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _isPlacingOrder ? null : _placeOrder,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(l10n.checkoutPlaceOrder),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseScheduledTime() async {
    final picked = await _pickScheduledTime(context);
    if (picked == null || !mounted) return;
    setState(() {
      _pickupMode = _PickupMode.scheduled;
      _scheduledTime = picked;
    });
  }

  Future<TimeOfDay?> _pickScheduledTime(BuildContext context) {
    return showTimePicker(
      context: context,
      initialTime: _isOpenNow
          ? TimeOfDay.fromDateTime(_now.add(const Duration(minutes: 30)))
          : const TimeOfDay(hour: OutletInfo.openHour, minute: 0),
    );
  }

  String get _pickupValue {
    if (_pickupMode == _PickupMode.asap || _scheduledTime == null)
      return 'ASAP';
    final t = _scheduledTime!;
    return DateFormat('h:mm a').format(DateTime(2000, 1, 1, t.hour, t.minute));
  }

  Future<void> _placeOrder() async {
    final l10n = AppLocalizations.of(context)!;
    final cartLines = ref.read(cartControllerProvider);
    setState(() => _errorMessage = null);

    if (cartLines.isEmpty) {
      setState(() => _errorMessage = l10n.checkoutErrorEmptyCart);
      return;
    }
    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty) {
      setState(() => _errorMessage = l10n.checkoutErrorGuestDetails);
      return;
    }
    if (_pickupMode == _PickupMode.scheduled) {
      if (_scheduledTime == null) {
        setState(() => _errorMessage = l10n.checkoutErrorPickTime);
        return;
      }
      if (!OutletInfo.isOpenAt(_scheduledTime!.hour)) {
        setState(
          () => _errorMessage = l10n.checkoutErrorOutletHours(l10n.outletHours),
        );
        return;
      }
    }

    setState(() => _isPlacingOrder = true);
    final order = PendingOrder(
      lines: cartLines.map(OrderLine.fromCartLine).toList(),
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      pickup: _pickupValue,
      placedAt: _now,
    );
    await ref.read(pendingOrderProvider.notifier).save(order);
    ref.read(cartControllerProvider.notifier).clear();
    if (!mounted) return;
    context.go('/pay');
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // A Material (not a decorated Container), so the pickup-time
    // RadioListTiles inside can paint their ink splashes.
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
