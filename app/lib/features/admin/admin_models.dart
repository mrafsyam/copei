/// The signed-in staff member's identity, as returned by `staffLookup`.
class StaffInfo {
  const StaffInfo({required this.email, required this.name, required this.role});

  factory StaffInfo.fromJson(Map<String, dynamic> json) {
    return StaffInfo(
      email: json['email'] as String,
      name: json['name'] as String? ?? '',
      role: json['role'] as String? ?? '',
    );
  }

  final String email;
  final String name;
  final String role;
}

/// One row of the admin order queue (`adminOrders`) — a superset of the
/// customer-facing order summary with who placed it.
class AdminOrderSummary {
  const AdminOrderSummary({
    required this.orderId,
    required this.createdAt,
    required this.orderStatus,
    required this.paymentStatus,
    required this.pickupTime,
    required this.total,
    required this.customerType,
    required this.customerName,
    required this.customerPhone,
    required this.memberId,
  });

  factory AdminOrderSummary.fromJson(Map<String, dynamic> json) {
    return AdminOrderSummary(
      orderId: json['orderId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      orderStatus: json['orderStatus'] as String,
      paymentStatus: json['paymentStatus'] as String,
      pickupTime: json['pickupTime'] as String,
      total: (json['total'] as num).toDouble(),
      customerType: json['customerType'] as String? ?? 'guest',
      customerName: json['customerName'] as String? ?? '',
      customerPhone: json['customerPhone'] as String? ?? '',
      memberId: json['memberId'] as String? ?? '',
    );
  }

  final String orderId;
  final DateTime createdAt;
  final String orderStatus;
  final String paymentStatus;
  final String pickupTime;
  final double total;
  final String customerType;
  final String customerName;
  final String customerPhone;
  final String memberId;
}

/// A full menu item as returned by `adminMenu` (unlike the customer-facing
/// `menu` action, includes unavailable items and edit-only fields).
class AdminMenuItem {
  const AdminMenuItem({
    required this.itemId,
    required this.category,
    required this.name,
    required this.description,
    required this.priceIced,
    required this.priceHot,
    required this.badge,
    required this.available,
    required this.sortOrder,
  });

  factory AdminMenuItem.fromJson(Map<String, dynamic> json) {
    return AdminMenuItem(
      itemId: json['itemId'] as String,
      category: json['category'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      priceIced: (json['priceIced'] as num?)?.toDouble(),
      priceHot: (json['priceHot'] as num?)?.toDouble(),
      badge: json['badge'] as String?,
      available: json['available'] as bool? ?? true,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  final String itemId;
  final String category;
  final String name;
  final String description;
  final double? priceIced;
  final double? priceHot;
  final String? badge;
  final bool available;
  final int sortOrder;
}

/// A `LoyaltyConfig` row (`adminLoyaltyConfig`).
class LoyaltyConfigEntry {
  const LoyaltyConfigEntry({
    required this.key,
    required this.value,
    required this.description,
  });

  factory LoyaltyConfigEntry.fromJson(Map<String, dynamic> json) {
    return LoyaltyConfigEntry(
      key: json['key'] as String,
      value: json['value']?.toString() ?? '',
      description: json['description'] as String? ?? '',
    );
  }

  final String key;
  final String value;
  final String description;
}

/// A rewards-catalog entry, admin-visible variant (`adminRewards`) that
/// includes inactive rewards too.
class AdminReward {
  const AdminReward({
    required this.rewardId,
    required this.name,
    required this.stampCost,
    required this.eligibleItems,
    required this.validityDays,
    required this.active,
  });

  factory AdminReward.fromJson(Map<String, dynamic> json) {
    return AdminReward(
      rewardId: json['rewardId'] as String,
      name: json['name'] as String,
      stampCost: (json['stampCost'] as num).toInt(),
      eligibleItems: json['eligibleItems'] as String? ?? '',
      validityDays: (json['validityDays'] as num?)?.toInt() ?? 30,
      active: json['active'] as bool? ?? true,
    );
  }

  final String rewardId;
  final String name;
  final int stampCost;
  final String eligibleItems;
  final int validityDays;
  final bool active;
}

/// Aggregate stats from `adminReport`.
class AdminReport {
  const AdminReport({
    required this.totalOrders,
    required this.paidOrders,
    required this.totalRevenue,
    required this.redemptions,
    required this.activeMembers,
    required this.generatedAt,
  });

  factory AdminReport.fromJson(Map<String, dynamic> json) {
    return AdminReport(
      totalOrders: (json['totalOrders'] as num).toInt(),
      paidOrders: (json['paidOrders'] as num).toInt(),
      totalRevenue: (json['totalRevenue'] as num).toDouble(),
      redemptions: (json['redemptions'] as num).toInt(),
      activeMembers: (json['activeMembers'] as num).toInt(),
      generatedAt: DateTime.parse(json['generatedAt'] as String),
    );
  }

  final int totalOrders;
  final int paidOrders;
  final double totalRevenue;
  final int redemptions;
  final int activeMembers;
  final DateTime generatedAt;
}
