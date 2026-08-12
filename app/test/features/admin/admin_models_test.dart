import 'package:copei_coffee/features/admin/admin_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StaffInfo.fromJson', () {
    test('parses fields', () {
      final staff = StaffInfo.fromJson(const {
        'email': 'staff@example.com',
        'name': 'Alice',
        'role': 'owner',
      });
      expect(staff.email, 'staff@example.com');
      expect(staff.name, 'Alice');
      expect(staff.role, 'owner');
    });
  });

  group('AdminOrderSummary.fromJson', () {
    test('parses a guest order', () {
      final order = AdminOrderSummary.fromJson(const {
        'orderId': 'CP1',
        'createdAt': '2026-01-01T00:00:00.000Z',
        'orderStatus': 'Received',
        'paymentStatus': 'Paid',
        'pickupTime': 'ASAP',
        'total': 12.5,
        'customerType': 'guest',
        'customerName': 'Bob',
        'customerPhone': '+60123456789',
      });
      expect(order.customerType, 'guest');
      expect(order.customerName, 'Bob');
      expect(order.memberId, '');
    });
  });

  group('AdminMenuItem.fromJson', () {
    test('parses availability and sortOrder', () {
      final item = AdminMenuItem.fromJson(const {
        'itemId': 'i1',
        'category': 'Latte',
        'name': 'Iced Latte',
        'available': false,
        'sortOrder': 3,
      });
      expect(item.available, isFalse);
      expect(item.sortOrder, 3);
    });

    test('defaults available to true and sortOrder to 0', () {
      final item = AdminMenuItem.fromJson(const {
        'itemId': 'i1',
        'category': 'Latte',
        'name': 'Iced Latte',
      });
      expect(item.available, isTrue);
      expect(item.sortOrder, 0);
    });
  });

  group('LoyaltyConfigEntry.fromJson', () {
    test('coerces a numeric value to a display string', () {
      final entry = LoyaltyConfigEntry.fromJson(const {
        'key': 'stampEarnRatePerRM',
        'value': 1,
        'description': 'Stamps per RM1',
      });
      expect(entry.value, '1');
    });
  });

  group('AdminReward.fromJson', () {
    test('parses active flag', () {
      final reward = AdminReward.fromJson(const {
        'rewardId': 'r1',
        'name': 'Free Cookie',
        'stampCost': 20,
        'active': false,
      });
      expect(reward.active, isFalse);
    });
  });

  group('AdminReport.fromJson', () {
    test('parses aggregate stats', () {
      final report = AdminReport.fromJson(const {
        'totalOrders': 100,
        'paidOrders': 90,
        'totalRevenue': 1234.5,
        'redemptions': 10,
        'activeMembers': 50,
        'generatedAt': '2026-01-01T00:00:00.000Z',
      });
      expect(report.totalOrders, 100);
      expect(report.totalRevenue, 1234.5);
      expect(report.activeMembers, 50);
    });
  });
}
