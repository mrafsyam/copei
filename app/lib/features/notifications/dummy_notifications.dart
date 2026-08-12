import 'notification_models.dart';

/// Sample data shown by [NotificationCenterScreen] when there's no live
/// backend to pull from (or, on request, as an explicitly-labeled demo
/// view even when signed in) — covers each notification type Phase 6
/// asks for: order status, voucher expiry, promotions, and stamp
/// milestones. Timestamps are relative to when the app runs so the feed
/// always reads as "recent" rather than a fixed date going stale.
List<NotificationItem> buildDummyNotifications() {
  final now = DateTime.now();
  return [
    NotificationItem(
      notificationId: 'dummy-1',
      title: 'Order CP-DEMO123',
      body: 'Your order is now Ready for pickup.',
      type: 'order_status',
      targetAudience: 'all',
      createdAt: now.subtract(const Duration(minutes: 12)),
    ),
    NotificationItem(
      notificationId: 'dummy-2',
      title: "Milestone reached!",
      body: "You've earned 50 stamps. Check the rewards catalog!",
      type: 'stamp_milestone',
      targetAudience: 'all',
      createdAt: now.subtract(const Duration(hours: 5)),
    ),
    NotificationItem(
      notificationId: 'dummy-3',
      title: 'Your voucher expires soon',
      body: 'Your Buy 1 Free 1 welcome voucher expires in 3 days — use it before it\'s gone!',
      type: 'voucher_expiry',
      targetAudience: 'all',
      createdAt: now.subtract(const Duration(hours: 20)),
    ),
    NotificationItem(
      notificationId: 'dummy-4',
      title: 'Weekend Special: 20% off Iced Lattes',
      body: 'This Saturday and Sunday only — show this notification at checkout.',
      type: 'promotion',
      targetAudience: 'all',
      createdAt: now.subtract(const Duration(days: 2)),
    ),
    NotificationItem(
      notificationId: 'dummy-5',
      title: 'Order CP-DEMO099',
      body: 'Your order has been received and is being prepared.',
      type: 'order_status',
      targetAudience: 'all',
      createdAt: now.subtract(const Duration(days: 3)),
    ),
  ];
}
