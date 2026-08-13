import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import '../../theme/illustrations.dart';

/// A "how close to your next treat" progress card — ties directly to the
/// backend's stamp-milestone notification logic (every 50 stamps, see
/// `LoyaltyService_accrueStamps_` in Code.gs), so what this shows is
/// exactly what triggers a "Milestone reached!" notification, not an
/// arbitrary made-up number.
class StampProgressCard extends StatelessWidget {
  const StampProgressCard({super.key, required this.stampBalance});

  final int stampBalance;

  static const _milestoneSize = 50;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentMilestone = (stampBalance ~/ _milestoneSize) * _milestoneSize;
    final nextMilestone = currentMilestone + _milestoneSize;
    final intoMilestone = stampBalance - currentMilestone;
    final progress = intoMilestone / _milestoneSize;
    final remaining = nextMilestone - stampBalance;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.roastGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.stampBalanceLabel,
                      style: const TextStyle(
                        color: AppColors.milkFoam,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$stampBalance',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 40,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const OutlineCupIllustration(size: 52, color: AppColors.amberLight),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation(AppColors.amberLight),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            remaining == _milestoneSize
                ? l10n.firstStampCta
                : l10n.stampsToMilestone(remaining),
            style: const TextStyle(
              color: AppColors.milkFoam,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
