import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../models/ascension_models.dart';
import 'tier_crest_painter.dart';

class FloorStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const FloorStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: color),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              style: AppTypography.hudTag.copyWith(color: color),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class InterFloorSpine extends StatelessWidget {
  final AscensionTier upperTier;
  final AscensionTier lowerTier;
  final int currentLevel;

  const InterFloorSpine({
    super.key,
    required this.upperTier,
    required this.lowerTier,
    required this.currentLevel,
  });

  @override
  Widget build(BuildContext context) {
    final isFilled = currentLevel > lowerTier.to;
    return SizedBox(
      height: AppSpacing.lg,
      width: double.infinity,
      child: CustomPaint(
        painter: _SpineConnectorPainter(
          isFilled: isFilled,
          fillColor: upperTier.color,
        ),
      ),
    );
  }
}

class _SpineConnectorPainter extends CustomPainter {
  final bool isFilled;
  final Color fillColor;

  const _SpineConnectorPainter({
    required this.isFilled,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final x = AppSpacing.md + AppSpacing.pathConnectorX;
    if (isFilled) {
      final paint = Paint()
        ..color = fillColor.withValues(alpha: 0.75)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    } else {
      final paint = Paint()
        ..color = AppColors.borderStrong
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      const dash = AppSpacing.xs;
      const gap = AppSpacing.xs;
      double y = 0;
      while (y < size.height) {
        final end = (y + dash).clamp(0.0, size.height);
        canvas.drawLine(Offset(x, y), Offset(x, end), paint);
        y += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SpineConnectorPainter oldDelegate) =>
      oldDelegate.isFilled != isFilled || oldDelegate.fillColor != fillColor;
}

class AscensionFloorCard extends StatelessWidget {
  final AscensionTier tier;
  final int currentLevel;
  final int currentXP;
  final Key? currentNodeKey;
  final void Function(int level) onTapNode;

  const AscensionFloorCard({
    super.key,
    required this.tier,
    required this.currentLevel,
    required this.currentXP,
    this.currentNodeKey,
    required this.onTapNode,
  });

  @override
  Widget build(BuildContext context) {
    final levels = [for (int l = tier.to; l >= tier.from; l--) l];
    final isCurrentFloor = currentLevel >= tier.from && currentLevel <= tier.to;
    final isClearedFloor = currentLevel > tier.to;
    final isLockedFloor = currentLevel < tier.from;
    final floorXpGap =
        (totalXPForLevel(tier.from) - currentXP).clamp(0, 9999999);

    final clearedInTier =
        levels.where((l) => l < currentLevel).length.clamp(0, levels.length);
    final tierProgress =
        levels.isEmpty ? 0.0 : (clearedInTier / levels.length).clamp(0.0, 1.0);

    final Widget card = HudPanel(
      useHeroGradient: isCurrentFloor,
      showBrackets: isCurrentFloor,
      bracketColor: tier.color.withValues(alpha: 0.75),
      borderWidth: isCurrentFloor ? 1.5 : 1.0,
      borderColor: isCurrentFloor
          ? tier.color
          : isClearedFloor
              ? tier.color.withValues(alpha: 0.3)
              : AppColors.border,
      earnedGlowColor: isCurrentFloor ? tier.color : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TierCrestWidget(
                level: tier.from,
                size: AppSpacing.crestSizeSm,
                isLocked: isLockedFloor,
                isCurrent: isCurrentFloor,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _FloorRankPill(rank: tier.rank, color: tier.color),
                        Text(
                          tier.name,
                          style: AppTypography.headingSmall.copyWith(
                            color: isLockedFloor
                                ? AppColors.textSecondary
                                : tier.color,
                          ),
                        ),
                        if (isCurrentFloor)
                          FloorStatusBadge(
                            label: 'YOU ARE HERE',
                            color: tier.color,
                          )
                        else if (isClearedFloor)
                          const FloorStatusBadge(
                            label: 'CLEARED',
                            color: AppColors.success,
                            icon: AppIcons.check,
                          )
                        else
                          FloorStatusBadge(
                            label: '+$floorXpGap XP',
                            color: AppColors.textMuted,
                            icon: AppIcons.lock,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Levels ${tier.from}–${tier.to} • ${tier.rewardTitle}',
                      style: AppTypography.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppSpacing.roundedFull,
            child: LinearProgressIndicator(
              value: isClearedFloor ? 1.0 : tierProgress,
              minHeight: AppSpacing.progressBarThin,
              backgroundColor: AppColors.bgMain,
              valueColor: AlwaysStoppedAnimation<Color>(
                isClearedFloor ? AppColors.success : tier.color,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (int i = 0; i < levels.length; i++)
            _FloorNodeRow(
              key: levels[i] == currentLevel ? currentNodeKey : null,
              level: levels[i],
              tier: tier,
              currentLevel: currentLevel,
              currentXP: currentXP,
              hasTopConnector: i > 0,
              hasBottomConnector: i < levels.length - 1,
              onTap: () => onTapNode(levels[i]),
            ),
        ],
      ),
    );

    return isClearedFloor ? Opacity(opacity: 0.78, child: card) : card;
  }
}

class _FloorRankPill extends StatelessWidget {
  final String rank;
  final Color color;

  const _FloorRankPill({required this.rank, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        rank.toUpperCase(),
        style: AppTypography.badge.copyWith(color: color),
      ),
    );
  }
}

class _FloorNodeRow extends StatelessWidget {
  final int level;
  final AscensionTier tier;
  final int currentLevel;
  final int currentXP;
  final bool hasTopConnector;
  final bool hasBottomConnector;
  final VoidCallback onTap;

  const _FloorNodeRow({
    super.key,
    required this.level,
    required this.tier,
    required this.currentLevel,
    required this.currentXP,
    required this.hasTopConnector,
    required this.hasBottomConnector,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final state = nodeStateForLevel(level, currentLevel);
    final milestone = isMilestoneLevel(level);
    final targetXp = totalXPForLevel(level);
    final xpGap = (targetXp - currentXP).clamp(0, targetXp);
    final isCurrent = state == AscensionNodeState.current;
    final isLocked = state == AscensionNodeState.locked;

    return AppPressable(
      onTap: onTap,
      enableHaptics: false,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
        ),
        child: IntrinsicHeight(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            decoration: isCurrent
                ? BoxDecoration(
                    color: tier.color.withValues(alpha: 0.12),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(
                      color: tier.color.withValues(alpha: 0.45),
                    ),
                  )
                : null,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: AppSpacing.pathRailWidth,
                  child: CustomPaint(
                    painter: _NodeRailSegmentPainter(
                      color: tier.color,
                      drawTop: hasTopConnector,
                      drawBottom: hasBottomConnector,
                      topFilled: level < currentLevel,
                      bottomFilled: level <= currentLevel,
                    ),
                    child: Center(
                      child: _NodeCircle(
                        level: level,
                        state: state,
                        tierColor: tier.color,
                        isMilestone: milestone,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                milestone
                                    ? 'Level $level • Milestone'
                                    : 'Level $level',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: isLocked
                                      ? AppColors.textMuted
                                      : AppColors.textPrimary,
                                  fontWeight: isCurrent
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            if (isLocked) ...[
                              const Icon(
                                AppIcons.lock,
                                size: 12,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                            ],
                            Text(
                              isLocked ? '+$xpGap XP' : '$targetXp XP',
                              style: AppTypography.labelSmall.copyWith(
                                color: isCurrent
                                    ? tier.color
                                    : state == AscensionNodeState.cleared ||
                                            isLocked
                                        ? AppColors.textMuted
                                        : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (isCurrent || state == AscensionNodeState.next) ...[
                          const SizedBox(height: AppSpacing.xs),
                          isCurrent
                              ? FloorStatusBadge(
                                  label: 'YOU ARE HERE',
                                  color: tier.color,
                                )
                              : FloorStatusBadge(
                                  label: '+$xpGap XP to unlock',
                                  color: AppColors.primary,
                                ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NodeRailSegmentPainter extends CustomPainter {
  final Color color;
  final bool drawTop;
  final bool drawBottom;
  final bool topFilled;
  final bool bottomFilled;

  const _NodeRailSegmentPainter({
    required this.color,
    required this.drawTop,
    required this.drawBottom,
    required this.topFilled,
    required this.bottomFilled,
  });

  void _drawDashed(Canvas canvas, double x, double startY, double endY) {
    final paint = Paint()
      ..color = AppColors.borderStrong
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    const dash = AppSpacing.xs;
    const gap = AppSpacing.xs;
    double y = startY;
    while (y < endY) {
      final next = (y + dash).clamp(startY, endY);
      canvas.drawLine(Offset(x, y), Offset(x, next), paint);
      y += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final midY = size.height / 2;

    if (drawTop) {
      if (topFilled) {
        final rect = Rect.fromLTRB(x - 2, 0, x + 2, midY);
        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color.withValues(alpha: 0.7), color],
          ).createShader(rect)
          ..strokeWidth = 2.5;
        canvas.drawLine(Offset(x, 0), Offset(x, midY), paint);
      } else {
        _drawDashed(canvas, x, 0, midY);
      }
    }

    if (drawBottom) {
      if (bottomFilled) {
        final rect = Rect.fromLTRB(x - 2, midY, x + 2, size.height);
        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, color.withValues(alpha: 0.75)],
          ).createShader(rect)
          ..strokeWidth = 2.5;
        canvas.drawLine(Offset(x, midY), Offset(x, size.height), paint);
      } else {
        _drawDashed(canvas, x, midY, size.height);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NodeRailSegmentPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.drawTop != drawTop ||
      oldDelegate.drawBottom != drawBottom ||
      oldDelegate.topFilled != topFilled ||
      oldDelegate.bottomFilled != bottomFilled;
}

class _NodeCircle extends StatelessWidget {
  final int level;
  final AscensionNodeState state;
  final Color tierColor;
  final bool isMilestone;

  const _NodeCircle({
    required this.level,
    required this.state,
    required this.tierColor,
    required this.isMilestone,
  });

  @override
  Widget build(BuildContext context) {
    final size = isMilestone
        ? AppSpacing.nodeSizeMilestone
        : AppSpacing.nodeSizeStandard;
    final reduce = AppMotion.reduceMotion(context);

    switch (state) {
      case AscensionNodeState.cleared:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: tierColor.withValues(alpha: 0.22),
            shape: BoxShape.circle,
            border: Border.all(color: tierColor.withValues(alpha: 0.75)),
          ),
          child: Center(
            child: Icon(
              AppIcons.check,
              size: isMilestone ? 17 : 15,
              color: tierColor,
            ),
          ),
        );
      case AscensionNodeState.current:
        return AppPulse(
          active: !reduce,
          maxScale: 1.07,
          child: Container(
            width: size + AppSpacing.xs + AppSpacing.xxs,
            height: size + AppSpacing.xs + AppSpacing.xxs,
            decoration: BoxDecoration(
              color: tierColor.withValues(alpha: 0.24),
              shape: BoxShape.circle,
              border: Border.all(color: tierColor, width: 2.5),
              boxShadow: [AppColors.earnedGlow(tierColor)],
            ),
            child: Center(
              child: Text(
                '$level',
                style: AppTypography.badge.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        );
      case AscensionNodeState.next:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.surface2,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          child: Center(
            child: Text(
              '$level',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      case AscensionNodeState.locked:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.surface2,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
          ),
          child: Center(
            child: Text(
              '$level',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ),
        );
    }
  }
}

