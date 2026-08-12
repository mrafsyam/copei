import 'package:copei_coffee/features/loyalty/loyalty_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Voucher.isUsable', () {
    Voucher voucher({required String status, required DateTime validUntil}) {
      return Voucher.fromJson({
        'voucherId': 'v1',
        'code': 'CODE1',
        'type': 'buy1free1',
        'eligibleItems': '',
        'validFrom': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        'validUntil': validUntil.toIso8601String(),
        'status': status,
        'source': 'welcome',
      });
    }

    test('true when active and not yet expired', () {
      final v = voucher(
        status: 'active',
        validUntil: DateTime.now().add(const Duration(days: 1)),
      );
      expect(v.isUsable, isTrue);
    });

    test('false when expired even if status is active', () {
      final v = voucher(
        status: 'active',
        validUntil: DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(v.isUsable, isFalse);
    });

    test('false when status is not active', () {
      final v = voucher(
        status: 'used',
        validUntil: DateTime.now().add(const Duration(days: 1)),
      );
      expect(v.isUsable, isFalse);
    });
  });

  group('Voucher.displayName', () {
    test('buy1free1 maps to a friendly label', () {
      final v = Voucher.fromJson(const {
        'voucherId': 'v1',
        'code': 'CODE1',
        'type': 'buy1free1',
      });
      expect(v.displayName, 'Buy 1 Free 1');
    });

    test('unrecognized type falls back to a generic label', () {
      final v = Voucher.fromJson(const {
        'voucherId': 'v1',
        'code': 'CODE1',
        'type': 'promo',
      });
      expect(v.displayName, 'Reward voucher');
    });
  });

  group('Reward.fromJson', () {
    test('parses fields with defaults', () {
      final reward = Reward.fromJson(const {
        'rewardId': 'r1',
        'name': 'Free Cookie',
        'stampCost': 20,
      });
      expect(reward.name, 'Free Cookie');
      expect(reward.stampCost, 20);
      expect(reward.validityDays, 30);
    });
  });

  group('StampTransaction.fromJson', () {
    test('parses amount and balanceAfter as ints', () {
      final txn = StampTransaction.fromJson(const {
        'txnId': 't1',
        'type': 'earned',
        'amount': 12,
        'balanceAfter': 62,
        'reference': 'CP1',
        'description': 'Order CP1',
        'createdAt': '2026-01-01T00:00:00.000Z',
      });
      expect(txn.amount, 12);
      expect(txn.balanceAfter, 62);
    });
  });
}
