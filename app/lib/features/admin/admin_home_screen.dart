import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/app_colors.dart';
import '../auth/auth_providers.dart';
import 'admin_loyalty_config_screen.dart';
import 'admin_menu_management_screen.dart';
import 'admin_models.dart';
import 'admin_notifications_screen.dart';
import 'admin_order_queue_screen.dart';
import 'admin_promotions_screen.dart';
import 'admin_reports_screen.dart';

/// Dashboard shown after a successful staff sign-in: a tile grid linking
/// to every admin capability (Phase 7).
class AdminHomeScreen extends ConsumerWidget {
  const AdminHomeScreen({super.key, required this.staff});

  final StaffInfo staff;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = <_AdminTile>[
      _AdminTile(
        icon: Icons.receipt_long,
        label: 'Order Queue',
        color: AppColors.amberDark,
        builder: (_) => const AdminOrderQueueScreen(),
      ),
      _AdminTile(
        icon: Icons.restaurant_menu,
        label: 'Menu',
        color: AppColors.roast,
        builder: (_) => const AdminMenuManagementScreen(),
      ),
      _AdminTile(
        icon: Icons.local_offer,
        label: 'Promotions',
        color: AppColors.red,
        builder: (_) => const AdminPromotionsScreen(),
      ),
      _AdminTile(
        icon: Icons.stars,
        label: 'Loyalty & Rewards',
        color: AppColors.success,
        builder: (_) => const AdminLoyaltyConfigScreen(),
      ),
      _AdminTile(
        icon: Icons.campaign,
        label: 'Notifications',
        color: AppColors.warning,
        builder: (_) => const AdminNotificationsScreen(),
      ),
      _AdminTile(
        icon: Icons.bar_chart,
        label: 'Reports',
        color: AppColors.espresso,
        builder: (_) => const AdminReportsScreen(),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        title: Text('Admin · ${staff.name.isEmpty ? staff.email : staff.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.2,
        children: [
          for (final tile in tiles)
            _AdminTileButton(tile: tile),
        ],
      ),
    );
  }
}

class _AdminTile {
  _AdminTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.builder,
  });

  final IconData icon;
  final String label;
  final Color color;
  final WidgetBuilder builder;
}

class _AdminTileButton extends StatelessWidget {
  const _AdminTileButton({required this.tile});

  final _AdminTile tile;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: tile.builder)),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tile.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(tile.icon, size: 26, color: tile.color),
              ),
              const SizedBox(height: 10),
              Text(
                tile.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
