import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/widgets/empty_state.dart';
import '../../theme/app_colors.dart';
import 'dummy_notifications.dart';
import 'notification_models.dart';
import 'notification_providers.dart';

const _typeIcons = {
  'order_status': Icons.receipt_long,
  'stamp_milestone': Icons.stars,
  'voucher_expiry': Icons.timer,
  'promotion': Icons.local_offer,
};

const _typeColors = {
  'order_status': AppColors.amberDark,
  'stamp_milestone': AppColors.success,
  'voucher_expiry': AppColors.warning,
  'promotion': AppColors.red,
};

/// In-app notification center (Phase 6). This is the real, working half
/// of "push notifications" — a feed pulled from the backend's
/// Notifications sheet, populated by staff (admin panel) or automatically
/// (order status changes, stamp milestones). True OS-level push alerts
/// additionally need a live Firebase project's FCM tokens; see
/// push_registration.dart for that (separate, unverifiable-here) half.
///
/// Shows a demo/sample toggle since a fresh, unconfigured backend or a
/// signed-out visitor has nothing real to display yet — the toggle is
/// always explicitly labeled so sample data is never mistaken for real
/// notifications.
class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  ConsumerState<NotificationCenterScreen> createState() => _NotificationCenterScreenState();
}

class _NotificationCenterScreenState extends ConsumerState<NotificationCenterScreen> {
  bool? _showDemoOverride;

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildBody(
          context,
          signedIn: true,
          realList: const [],
          loadError: error.toString(),
        ),
        data: (list) => _buildBody(
          context,
          signedIn: list != null,
          realList: list ?? const [],
          loadError: null,
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required bool signedIn,
    required List<NotificationItem> realList,
    required String? loadError,
  }) {
    // Default to demo data when there's nothing real to show yet, but let
    // the visitor flip back and forth freely.
    final showDemo = _showDemoOverride ?? (!signedIn || realList.isEmpty);
    final list = showDemo ? buildDummyNotifications() : realList;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: showDemo ? AppColors.amberPale : Colors.transparent,
          child: Row(
            children: [
              if (showDemo) ...[
                const Icon(Icons.visibility_outlined, size: 16, color: AppColors.roast),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  showDemo
                      ? 'Showing sample notifications (demo data)'
                      : 'Your notifications',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: showDemo ? AppColors.roast : AppColors.ink,
                  ),
                ),
              ),
              if (signedIn)
                TextButton(
                  onPressed: () => setState(() => _showDemoOverride = !showDemo),
                  child: Text(showDemo ? 'Show mine' : 'Show sample'),
                ),
            ],
          ),
        ),
        if (!signedIn)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Sign in to see your real notifications. This is sample data '
              'so you can see what the notification center looks like.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkSoft),
            ),
          ),
        if (loadError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Could not load your notifications: $loadError',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ),
        const SizedBox(height: 4),
        Expanded(
          child: list.isEmpty
              ? const EmptyState(
                  icon: Icons.notifications_none,
                  title: 'No notifications yet.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) => _NotificationTile(item: list[index]),
                ),
        ),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final NotificationItem item;

  @override
  Widget build(BuildContext context) {
    final color = _typeColors[item.type] ?? AppColors.roast;
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          shape: BoxShape.circle,
        ),
        child: Icon(_typeIcons[item.type] ?? Icons.notifications, color: color, size: 20),
      ),
      title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(item.body),
      trailing: Text(
        DateFormat('d MMM, h:mm a').format(item.createdAt.toLocal()),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft),
      ),
      isThreeLine: item.body.length > 40,
    );
  }
}
