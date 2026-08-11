class Voucher {
  const Voucher({
    required this.voucherId,
    required this.code,
    required this.type,
    required this.eligibleItems,
    required this.validFrom,
    required this.validUntil,
    required this.status,
    required this.source,
  });

  factory Voucher.fromJson(Map<String, dynamic> json) {
    return Voucher(
      voucherId: json['voucherId'] as String,
      code: json['code'] as String,
      type: json['type'] as String? ?? '',
      eligibleItems: json['eligibleItems'] as String? ?? '',
      validFrom: DateTime.tryParse(json['validFrom'] as String? ?? '') ??
          DateTime.now(),
      validUntil: DateTime.tryParse(json['validUntil'] as String? ?? '') ??
          DateTime.now(),
      status: json['status'] as String? ?? 'active',
      source: json['source'] as String? ?? '',
    );
  }

  final String voucherId;
  final String code;
  final String type;
  final String eligibleItems;
  final DateTime validFrom;
  final DateTime validUntil;
  final String status;
  final String source;

  bool get isUsable =>
      status == 'active' && validUntil.isAfter(DateTime.now());

  String get displayName {
    switch (type) {
      case 'buy1free1':
        return 'Buy 1 Free 1';
      default:
        return 'Reward voucher';
    }
  }
}

class Reward {
  const Reward({
    required this.rewardId,
    required this.name,
    required this.stampCost,
    required this.eligibleItems,
    required this.validityDays,
  });

  factory Reward.fromJson(Map<String, dynamic> json) {
    return Reward(
      rewardId: json['rewardId'] as String,
      name: json['name'] as String? ?? '',
      stampCost: (json['stampCost'] as num?)?.toInt() ?? 0,
      eligibleItems: json['eligibleItems'] as String? ?? '',
      validityDays: (json['validityDays'] as num?)?.toInt() ?? 30,
    );
  }

  final String rewardId;
  final String name;
  final int stampCost;
  final String eligibleItems;
  final int validityDays;
}

class StampTransaction {
  const StampTransaction({
    required this.txnId,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.reference,
    required this.description,
    required this.createdAt,
  });

  factory StampTransaction.fromJson(Map<String, dynamic> json) {
    return StampTransaction(
      txnId: json['txnId'] as String,
      type: json['type'] as String? ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balanceAfter'] as num?)?.toInt() ?? 0,
      reference: json['reference'] as String? ?? '',
      description: json['description'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
              DateTime.now(),
    );
  }

  final String txnId;
  final String type;
  final int amount;
  final int balanceAfter;
  final String reference;
  final String description;
  final DateTime createdAt;
}
