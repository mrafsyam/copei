import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// A small colored rounded-pill badge with an icon — used for order
/// status, payment status, and similar short state labels wherever a
/// plain `Text` felt flat.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
  });

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  /// Common presets keyed by the order/payment status strings the backend
  /// sends (always English — these are the canonical Sheet values, not
  /// user-facing text). [label] is what's actually displayed — pass a
  /// localized string via `orderStatusLabel`/`paymentStatusLabel`; when
  /// omitted this falls back to the raw [status] so existing call sites
  /// without a localized label still work.
  factory StatusPill.forStatus(String status, {String? label}) {
    final display = label ?? status;
    switch (status) {
      case 'Received':
        return StatusPill(
          label: display,
          color: AppColors.warning,
          background: AppColors.warningBg,
          icon: Icons.inbox_rounded,
        );
      case 'Preparing':
        return StatusPill(
          label: display,
          color: AppColors.amberDark,
          background: AppColors.amberPale,
          icon: Icons.local_cafe,
        );
      case 'Ready':
        return StatusPill(
          label: display,
          color: AppColors.success,
          background: AppColors.successBg,
          icon: Icons.notifications_active,
        );
      case 'Completed':
        return StatusPill(
          label: display,
          color: AppColors.inkSoft,
          background: const Color(0xFFEDEAE3),
          icon: Icons.check_circle,
        );
      case 'Paid':
        return StatusPill(
          label: display,
          color: AppColors.success,
          background: AppColors.successBg,
          icon: Icons.verified,
        );
      case 'Refunded':
        return StatusPill(
          label: display,
          color: AppColors.error,
          background: AppColors.errorBg,
          icon: Icons.undo,
        );
      case 'Pending':
        return StatusPill(
          label: display,
          color: AppColors.warning,
          background: AppColors.warningBg,
          icon: Icons.hourglass_top,
        );
      default:
        return StatusPill(
          label: display,
          color: AppColors.inkSoft,
          background: const Color(0xFFEDEAE3),
          icon: Icons.info_outline,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
