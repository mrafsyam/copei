/// One row from the `Notifications` sheet tab, as returned by the
/// `notifications` action — either staff-authored (admin panel) or
/// system-generated (order status changes, stamp milestones).
class NotificationItem {
  const NotificationItem({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.type,
    required this.targetAudience,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      notificationId: json['notificationId'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      type: json['type'] as String? ?? 'promotion',
      targetAudience: json['targetAudience'] as String? ?? 'all',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  final String notificationId;
  final String title;
  final String body;
  final String type;
  final String targetAudience;
  final DateTime createdAt;
}
