import 'package:copei_coffee/features/notifications/notification_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotificationItem.fromJson', () {
    test('parses a system-generated order status notification', () {
      final item = NotificationItem.fromJson(const {
        'notificationId': 'ntf1',
        'title': 'Order CP1',
        'body': 'Your order is now Ready.',
        'type': 'order_status',
        'targetAudience': 'member123',
        'createdAt': '2026-01-01T00:00:00.000Z',
      });
      expect(item.notificationId, 'ntf1');
      expect(item.type, 'order_status');
      expect(item.targetAudience, 'member123');
      expect(item.createdAt, DateTime.parse('2026-01-01T00:00:00.000Z'));
    });

    test('defaults type to promotion and targetAudience to all', () {
      final item = NotificationItem.fromJson(const {
        'notificationId': 'ntf2',
        'title': 'Sale',
        'body': '20% off',
        'createdAt': '2026-01-01T00:00:00.000Z',
      });
      expect(item.type, 'promotion');
      expect(item.targetAudience, 'all');
    });
  });
}
