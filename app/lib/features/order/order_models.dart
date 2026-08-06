import '../cart/cart_models.dart';

class OrderLineSummary {
  const OrderLineSummary({
    required this.itemId,
    required this.name,
    required this.variant,
    required this.addOns,
    required this.quantity,
    required this.lineTotal,
  });

  factory OrderLineSummary.fromJson(Map<String, dynamic> json) {
    return OrderLineSummary(
      itemId: json['itemId'] as String? ?? '',
      name: json['name'] as String? ?? '',
      variant: json['variant'] as String? ?? '',
      addOns: (json['addOns'] as List<dynamic>? ?? [])
          .map((e) => CartAddOn.fromJson(e as Map<String, dynamic>))
          .toList(),
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      lineTotal: (json['lineTotal'] as num?)?.toDouble() ?? 0,
    );
  }

  final String itemId;
  final String name;
  final String variant;
  final List<CartAddOn> addOns;
  final int quantity;
  final double lineTotal;

  /// Per-unit price backed out of the stored line total, since the order
  /// snapshot only kept the combined total. Used to reconstruct a
  /// [CartLine] for "reorder" — see order_history_screen.dart.
  double get unitPrice {
    final addOnTotal = addOns.fold(0.0, (sum, a) => sum + a.price);
    return quantity == 0 ? 0 : (lineTotal / quantity) - addOnTotal;
  }
}

/// The set of statuses an order moves through — see requirements.md §3.6
/// and the admin panel spec in plan.md Phase 7.
enum OrderStatus { received, preparing, ready, completed, unknown }

OrderStatus _parseStatus(String? raw) {
  switch (raw) {
    case 'Received':
      return OrderStatus.received;
    case 'Preparing':
      return OrderStatus.preparing;
    case 'Ready':
      return OrderStatus.ready;
    case 'Completed':
      return OrderStatus.completed;
    default:
      return OrderStatus.unknown;
  }
}

class OrderSummary {
  const OrderSummary({
    required this.orderId,
    required this.status,
    required this.paymentStatus,
    required this.pickupTime,
    required this.total,
    required this.items,
    this.createdAt,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    return OrderSummary(
      orderId: json['orderId'] as String,
      status: _parseStatus(json['orderStatus'] as String?),
      paymentStatus: json['paymentStatus'] as String? ?? 'Pending',
      pickupTime: json['pickupTime'] as String? ?? 'ASAP',
      total: (json['total'] as num?)?.toDouble() ?? 0,
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => OrderLineSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: json['createdAt'] as String?,
    );
  }

  final String orderId;
  final OrderStatus status;
  final String paymentStatus;
  final String pickupTime;
  final double total;
  final List<OrderLineSummary> items;
  final String? createdAt;
}
