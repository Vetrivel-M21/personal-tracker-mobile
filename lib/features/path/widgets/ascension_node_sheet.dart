import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/level_badge.dart';
import '../../../widgets/rank_badge.dart';
import '../models/ascension_models.dart';
import 'ascension_floor_card.dart';
import 'tier_crest_painter.dart';

class TowerRankRail extends StatelessWidget {
  final List<AscensionTier> floorsTopToBottom;
  final int currentLevel;
  final AscensionTier currentTier;
  final void Function(int towerIndex) onSelectFloor;

  const TowerRankRail({
    super.key,
    required this.floorsTopToBottom,
    required this.currentLevel,
    required this.currentTier,
    required this.onSelectFloor,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    return SizedBox(
      width: AppSpacing.minTouchTarget,
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < floorsTopToBottom.length; i++)
                _buildRailChip(
                  tier: floorsTopToBottom[i],
                  isCurrent: floorsTopToBottom[i].rank == currentTier.rank,
                  isCleared: currentLevel > floorsTopToBottom[i].to,
                  reduce: reduce,
                  onTap: () => onSelectFloor(i),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortRailLabel(String rank) {
    switch (rank.toUpperCase()) {
      case 'NATIONAL':
        return 'NAT';
      case 'MONARCH':
        return 'MNC';
      case 'ASCENDED':
        return 'ASC';
      case 'MYTHIC':
        return 'MYT';
      case 'APEX':
        return 'APX';
      default:
        return rank.toUpperCase();
    }
  }

  Widget _buildRailChip({
    required AscensionTier tier,
    required bool isCurrent,
    required bool isCleared,
    required bool reduce,
    required VoidCallback onTap,
  }) {
    final shortLabel = _shortRailLabel(tier.rank);
    return InkWell(
      borderRadius: AppSpacing.roundedSm,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSpacing.minTouchTarget,
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: Center(
          child: AnimatedContainer(
            duration: reduce ? Duration.zero : AppMotion.fast,
            width: isCurrent
                ? AppSpacing.pathRailChipWidth + AppSpacing.xs
                : AppSpacing.pathRailChipMinWidth + AppSpacing.xs,
            height: AppSpacing.pathRailChipHeight,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: isCurrent
                  ? tier.color
                  : isCleared
                      ? tier.color.withValues(alpha: 0.25)
                      : AppColors.surface2,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(
                color: isCurrent
                    ? tier.color
                    : tier.color.withValues(alpha: 0.4),
              ),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                shortLabel,
                style: AppTypography.hudTag.copyWith(
                  color: isCurrent ? AppColors.bgMain : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AscensionNodeSheet extends StatelessWidget {
  final int level;
  final AscensionTier tier;
  final int currentXP;
  final int targetXP;
  final int remainingXP;
  final int? etaDays;
  final double progress;
  final bool isUnlocked;
  final bool isCurrent;

  const AscensionNodeSheet({
    super.key,
    required this.level,
    required this.tier,
    required this.currentXP,
    required this.targetXP,
    required this.remainingXP,
    required this.etaDays,
    required this.progress,
    required this.isUnlocked,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor = isUnlocked ? AppColors.success : tier.color;
    final String statusText = isCurrent
        ? 'CURRENT FLOOR'
        : isUnlocked
            ? 'UNLOCKED'
            : 'LOCKED';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: AppSpacing.dragHandleWidth,
                height: AppSpacing.dragHandleHeight,
                decoration: const BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: AppSpacing.roundedFull,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: TierCrestWidget(
                level: level,
                size: AppSpacing.crestSizeLg,
                isLocked: !isUnlocked,
                isCurrent: isCurrent,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LevelBadge(level: level, isEarned: isCurrent),
                  RankBadge(rank: tier.rank, isEarned: isUnlocked),
                  FloorStatusBadge(
                    label: statusText,
                    color: statusColor,
                    icon: isUnlocked ? AppIcons.unlock : AppIcons.lock,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Level $level • ${tier.name}',
              style: AppTypography.headingMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Reward Title: ${tier.rewardTitle}',
              style: AppTypography.bodySmall.copyWith(color: AppColors.gold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            HudPanel(
              backgroundColor: AppColors.surface2,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('XP PROGRESS', style: AppTypography.hudTag),
                      Text(
                        '$currentXP / $targetXP XP',
                        style: AppTypography.badge.copyWith(color: tier.color),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ClipRRect(
                    borderRadius: AppSpacing.roundedFull,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: AppSpacing.progressBarHeight,
                      backgroundColor: AppColors.bgMain,
                      valueColor: AlwaysStoppedAnimation<Color>(tier.color),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: _SheetStatBox(
                          label: 'REMAINING XP',
                          value: remainingXP == 0 ? '0 XP' : '$remainingXP XP',
                          color: remainingXP == 0
                              ? AppColors.success
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _SheetStatBox(
                          label: 'ETA AT PACE',
                          value: remainingXP == 0
                              ? 'Reached'
                              : etaDays != null
                                  ? '~$etaDays days'
                                  : '--',
                          color: remainingXP == 0
                              ? AppColors.success
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetStatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SheetStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.hudTag),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.titleMedium.copyWith(color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

