import '../features/order/order_models.dart';
import '../l10n/gen/app_localizations.dart';

/// Localized display text for an [OrderStatus] — the enum itself stays
/// English-keyed (it's parsed from/compared against the backend's Sheet
/// values), only the label shown to the user changes per-locale.
String orderStatusLabel(AppLocalizations l10n, OrderStatus status) {
  switch (status) {
    case OrderStatus.received:
      return l10n.statusReceived;
    case OrderStatus.preparing:
      return l10n.statusPreparing;
    case OrderStatus.ready:
      return l10n.statusReady;
    case OrderStatus.completed:
      return l10n.statusCompleted;
    case OrderStatus.unknown:
      return l10n.statusUnknown;
  }
}

/// The canonical (always-English) key for an [OrderStatus], matching the
/// switch cases in `StatusPill.forStatus` — pass this as the pill's
/// `status` argument (for color selection) alongside `orderStatusLabel`
/// (for the displayed text).
String orderStatusCanonical(OrderStatus status) {
  switch (status) {
    case OrderStatus.received:
      return 'Received';
    case OrderStatus.preparing:
      return 'Preparing';
    case OrderStatus.ready:
      return 'Ready';
    case OrderStatus.completed:
      return 'Completed';
    case OrderStatus.unknown:
      return 'Unknown';
  }
}

/// Same idea for the raw payment-status strings the backend sends
/// ('Paid'/'Pending'/'Refunded'/...) — falls back to the raw value for
/// anything not in that known set, so an unexpected backend value still
/// displays instead of disappearing.
String paymentStatusLabel(AppLocalizations l10n, String status) {
  switch (status) {
    case 'Paid':
      return l10n.statusPaid;
    case 'Pending':
      return l10n.statusPending;
    case 'Refunded':
      return l10n.statusRefunded;
    case 'Received':
      return l10n.statusReceived;
    case 'Preparing':
      return l10n.statusPreparing;
    case 'Ready':
      return l10n.statusReady;
    case 'Completed':
      return l10n.statusCompleted;
    default:
      return status;
  }
}
