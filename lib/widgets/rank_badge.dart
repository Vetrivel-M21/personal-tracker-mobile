import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../features/path/models/ascension_models.dart';

class RankBadge extends StatelessWidget {
  final String rank; // 'E', 'D', 'C', 'B', 'A', 'S', 'National', 'Monarch'
  final bool isEarned;

  const RankBadge({
    super.key,
    required this.rank,
    this.isEarned = false,
  });

  factory RankBadge.fromXP(int xp) {
    final level = levelFromXP(xp);
    final tier = tierForLevel(level);
    return RankBadge(rank: tier.rank);
  }

  Color _getRankColor() => AppColors.rankAccent(rank);

  String _displayRankLabel() {
    final upper = rank.trim().toUpperCase();
    if (upper == 'NATIONAL' || upper == 'MONARCH') {
      return upper;
    }
    return '$upper-RANK';
  }

  @override
  Widget build(BuildContext context) {
    final color = _getRankColor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: AppSpacing.roundedFull,
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1),
        boxShadow: isEarned ? [AppColors.earnedGlow(color)] : null,
      ),
      child: Text(
        _displayRankLabel(),
        style: AppTypography.badge.copyWith(color: color),
      ),
    );
  }
}
