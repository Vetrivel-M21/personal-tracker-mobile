import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/ascension_models.dart';
import '../widgets/tier_crest_painter.dart';

class AscensionPathScreen extends ConsumerStatefulWidget {
  final double avgXpPerDay;

  const AscensionPathScreen({
    super.key,
    this.avgXpPerDay = 120.0,
  });

  @override
  ConsumerState<AscensionPathScreen> createState() =>
      _AscensionPathScreenState();
}

class _AscensionPathScreenState extends ConsumerState<AscensionPathScreen> {
  final ScrollController _scrollController = ScrollController();

  // Floors ordered bottom-to-top via reverse: true (Level 1 at bottom, Level 99 at top).
  final List<AscensionTier> _floors = kAscensionTiers;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToCurrent());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _jumpToCurrent() {
    if (!_scrollController.hasClients) return;
    final xp = ref.read(authNotifierProvider).user?.xp ?? 0;
    final currentLevel = levelFromXP(xp);
    final floorIdx =
        _floors.indexWhere((t) => currentLevel >= t.from && currentLevel <= t.to);
    if (floorIdx < 0) return;
    final approxOffset = (floorIdx * 280.0)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    if (AppMotion.reduceMotion(context)) {
      _scrollController.jumpTo(approxOffset);
    } else {
      _scrollController.animateTo(
        approxOffset,
        duration: AppMotion.standard,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _showNodeDetails(BuildContext context, int level, int currentXP) {
    HapticFeedback.selectionClick();
    final tier = tierForLevel(level);
    final targetXP = totalXPForLevel(level);
    final remaining = (targetXP - currentXP).clamp(0, targetXP);
    final etaDays = estimateDaysToLevel(level, currentXP, widget.avgXpPerDay);
    final progress = targetXP > 0 ? (currentXP / targetXP).clamp(0.0, 1.0) : 1.0;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  TierCrestWidget(level: level, size: 52),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LEVEL $level • ${tier.rank}-RANK',
                          style: AppTypography.hudTag.copyWith(color: tier.color),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tier.name,
                          style: AppTypography.headingMedium,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: remaining == 0
                          ? AppColors.successMuted
                          : tier.color.withValues(alpha: 0.14),
                      borderRadius: AppSpacing.roundedSm,
                      border: Border.all(
                        color: remaining == 0
                            ? AppColors.success.withValues(alpha: 0.5)
                            : tier.color.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      remaining == 0 ? 'UNLOCKED' : 'LOCKED',
                      style: AppTypography.badge.copyWith(
                        color: remaining == 0 ? AppColors.success : tier.color,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('TIER TITLE REWARD', style: AppTypography.hudTag),
                        Text(
                          tier.rewardTitle,
                          style: AppTypography.badge.copyWith(
                            color: AppColors.gold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: AppSpacing.roundedFull,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: AppColors.bgMain,
                        valueColor: AlwaysStoppedAnimation<Color>(tier.color),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$currentXP / $targetXP XP',
                          style: AppTypography.labelSmall,
                        ),
                        Text(
                          remaining == 0
                              ? 'Reached'
                              : '$remaining XP left${etaDays != null ? ' • ~$etaDays d' : ''}',
                          style: AppTypography.labelSmall.copyWith(
                            color: remaining == 0
                                ? AppColors.success
                                : AppColors.textSecondary,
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    final currentXP = user?.xp ?? 0;
    final currentLevel = levelFromXP(currentXP);
    final currentTier = tierForLevel(currentLevel);
    final currentTierIndex = _floors.indexOf(currentTier);
    final nextTier = currentTierIndex >= 0 && currentTierIndex < _floors.length - 1
        ? _floors[currentTierIndex + 1]
        : null;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Ascension Path', style: AppTypography.headingLarge),
        actions: [
          TextButton.icon(
            onPressed: () {
              HapticFeedback.lightImpact();
              _jumpToCurrent();
            },
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: const Text('Jump to me'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: _buildStandingHeroHeader(
                currentLevel: currentLevel,
                currentXP: currentXP,
                currentTier: currentTier,
                nextTier: nextTier,
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      reverse: true,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.sm,
                        104,
                      ),
                      itemCount: _floors.length,
                      itemBuilder: (context, index) {
                        final tier = _floors[index];
                        return _AscensionFloorCard(
                          tier: tier,
                          currentLevel: currentLevel,
                          currentXP: currentXP,
                          onTapNode: (lvl) =>
                              _showNodeDetails(context, lvl, currentXP),
                        );
                      },
                    ),
                  ),
                  // Mini-map rank scrubber on right edge
                  SizedBox(
                    width: 44,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: _floors.reversed.map((t) {
                        final isCurrent = t.rank == currentTier.rank;
                        final isCleared = currentLevel > t.to;
                        return InkWell(
                          borderRadius: AppSpacing.roundedSm,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            final idx = _floors.indexOf(t);
                            if (_scrollController.hasClients) {
                              _scrollController.animateTo(
                                (idx * 280.0).clamp(
                                  0.0,
                                  _scrollController.position.maxScrollExtent,
                                ),
                                duration: AppMotion.reduceMotion(context)
                                    ? Duration.zero
                                    : AppMotion.standard,
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: AnimatedContainer(
                              duration: AppMotion.reduceMotion(context)
                                  ? Duration.zero
                                  : AppMotion.fast,
                              width: isCurrent ? 34 : 24,
                              height: 18,
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? t.color
                                    : isCleared
                                        ? t.color.withValues(alpha: 0.28)
                                        : AppColors.surface2,
                                borderRadius: AppSpacing.roundedSm,
                                border: Border.all(
                                  color: isCurrent
                                      ? t.color
                                      : t.color.withValues(alpha: 0.4),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                t.rank.length > 2
                                    ? t.rank.substring(0, 1)
                                    : t.rank,
                                style: AppTypography.hudTag.copyWith(
                                  fontSize: 9,
                                  color: isCurrent
                                      ? AppColors.bgMain
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStandingHeroHeader({
    required int currentLevel,
    required int currentXP,
    required AscensionTier currentTier,
    required AscensionTier? nextTier,
  }) {
    final isMax = currentLevel >= 99;
    final levelStartXP = totalXPForLevel(currentLevel);
    final nextLevelXP = totalXPForLevel((currentLevel + 1).clamp(1, 99));
    final span = (nextLevelXP - levelStartXP).clamp(1, 999999);
    final into = (currentXP - levelStartXP).clamp(0, span);
    final progress = isMax ? 1.0 : (into / span).clamp(0.0, 1.0);
    final xpToNext = isMax ? 0 : (nextLevelXP - currentXP).clamp(0, nextLevelXP);

    final nextRankEta = nextTier != null
        ? estimateDaysToLevel(nextTier.from, currentXP, widget.avgXpPerDay)
        : null;

    return HudPanel(
      useHeroGradient: true,
      showBrackets: true,
      bracketColor: currentTier.color.withValues(alpha: 0.75),
      borderColor: currentTier.color.withValues(alpha: 0.55),
      earnedGlowColor: currentTier.color,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppPulse(
                active: true,
                maxScale: 1.04,
                child: TierCrestWidget(level: currentLevel, size: 52),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'LV. $currentLevel',
                          style: AppTypography.levelNumber.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: currentTier.color.withValues(alpha: 0.16),
                            borderRadius: AppSpacing.roundedSm,
                            border: Border.all(
                              color: currentTier.color.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            '${currentTier.rank} • ${currentTier.name.toUpperCase()}',
                            style: AppTypography.hudTag.copyWith(
                              color: currentTier.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isMax
                          ? 'ASCENDED • MAX LEVEL REACHED'
                          : '$xpToNext XP to Level ${currentLevel + 1}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppSpacing.roundedFull,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.bgMain,
              valueColor: AlwaysStoppedAnimation<Color>(currentTier.color),
            ),
          ),
          if (nextTier != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'NEXT RANK: ${nextTier.rank} (${nextTier.rewardTitle})',
                  style: AppTypography.hudTag.copyWith(
                    color: nextTier.color,
                  ),
                ),
                Text(
                  nextRankEta != null ? '~$nextRankEta d' : 'Lv. ${nextTier.from}',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AscensionFloorCard extends StatelessWidget {
  final AscensionTier tier;
  final int currentLevel;
  final int currentXP;
  final void Function(int level) onTapNode;

  const _AscensionFloorCard({
    required this.tier,
    required this.currentLevel,
    required this.currentXP,
    required this.onTapNode,
  });

  @override
  Widget build(BuildContext context) {
    final levels = [for (int l = tier.to; l >= tier.from; l--) l];
    final isCurrentFloor = currentLevel >= tier.from && currentLevel <= tier.to;
    final isClearedFloor = currentLevel > tier.to;
    final clearedInTier =
        levels.where((l) => l < currentLevel).length.clamp(0, levels.length);
    final tierProgress =
        levels.isEmpty ? 0.0 : (clearedInTier / levels.length).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: HudPanel(
        useHeroGradient: isCurrentFloor,
        showBrackets: isCurrentFloor,
        bracketColor: tier.color.withValues(alpha: 0.7),
        borderColor: isCurrentFloor
            ? tier.color
            : isClearedFloor
                ? tier.color.withValues(alpha: 0.35)
                : AppColors.border,
        earnedGlowColor: isCurrentFloor ? tier.color : null,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TierCrestWidget(level: tier.from, size: 40),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${tier.rank} • ${tier.name}',
                            style: AppTypography.headingSmall.copyWith(
                              color: tier.color,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          if (isCurrentFloor)
                            _FloorBadge(label: 'ACTIVE', color: tier.color)
                          else if (isClearedFloor)
                            const _FloorBadge(
                              label: 'CLEARED',
                              color: AppColors.success,
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Levels ${tier.from}–${tier.to} • Title: ${tier.rewardTitle}',
                        style: AppTypography.bodySmall,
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
                minHeight: 4,
                backgroundColor: AppColors.bgMain,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isClearedFloor ? AppColors.success : tier.color,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            CustomPaint(
              painter: _FloorConnectorPainter(
                tier: tier,
                currentLevel: currentLevel,
                nodeCount: levels.length,
              ),
              child: Column(
                children: levels.map((lvl) {
                  final state = nodeStateForLevel(lvl, currentLevel);
                  final milestone = isMilestoneLevel(lvl);
                  final xpNeeded =
                      (totalXPForLevel(lvl) - currentXP).clamp(0, 999999);
                  return AppPressable(
                    onTap: () => onTapNode(lvl),
                    enableHaptics: false,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 4,
                        ),
                        decoration: state == AscensionNodeState.current
                            ? BoxDecoration(
                                color: tier.color.withValues(alpha: 0.1),
                                borderRadius: AppSpacing.roundedMd,
                              )
                            : null,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              child: Center(
                                child: _NodeCircle(
                                  level: lvl,
                                  state: state,
                                  tierColor: tier.color,
                                  isMilestone: milestone,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      milestone
                                          ? 'Level $lvl • Milestone'
                                          : 'Level $lvl',
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: state == AscensionNodeState.locked
                                            ? AppColors.textMuted
                                            : AppColors.textPrimary,
                                        fontWeight:
                                            state == AscensionNodeState.current
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (state == AscensionNodeState.current) ...[
                                    const SizedBox(width: 6),
                                    _FloorBadge(label: 'YOU', color: tier.color),
                                  ] else if (state == AscensionNodeState.next) ...[
                                    const SizedBox(width: 6),
                                    _FloorBadge(
                                      label: '+$xpNeeded XP',
                                      color: AppColors.primary,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              '${totalXPForLevel(lvl)} XP',
                              style: AppTypography.labelSmall.copyWith(
                                color: state == AscensionNodeState.current
                                    ? tier.color
                                    : AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloorBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _FloorBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: AppSpacing.roundedSm,
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: AppTypography.hudTag.copyWith(fontSize: 9, color: color),
      ),
    );
  }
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
    final size = isMilestone ? 34.0 : 26.0;
    switch (state) {
      case AscensionNodeState.cleared:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: tierColor,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$level',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.bgMain,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      case AscensionNodeState.current:
        return AppPulse(
          active: true,
          maxScale: 1.08,
          child: Container(
            width: size + 6,
            height: size + 6,
            decoration: BoxDecoration(
              color: tierColor.withValues(alpha: 0.22),
              shape: BoxShape.circle,
              border: Border.all(color: tierColor, width: 2.5),
              boxShadow: [AppColors.earnedGlow(tierColor)],
            ),
            child: Center(
              child: Text(
                '$level',
                style: AppTypography.labelSmall.copyWith(
                  color: tierColor,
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
            border: Border.all(color: tierColor, width: 1.5),
          ),
          child: Center(
            child: Text(
              '$level',
              style: AppTypography.labelSmall.copyWith(color: tierColor),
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
            border: Border.all(
              color: isMilestone
                  ? AppColors.gold.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(
              '$level',
              style: AppTypography.labelSmall.copyWith(
                color: isMilestone ? AppColors.gold : AppColors.textMuted,
              ),
            ),
          ),
        );
    }
  }
}

class _FloorConnectorPainter extends CustomPainter {
  final AscensionTier tier;
  final int currentLevel;
  final int nodeCount;

  const _FloorConnectorPainter({
    required this.tier,
    required this.currentLevel,
    required this.nodeCount,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (nodeCount <= 1) return;
    const x = 22.0;
    final bgPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(x, 20), Offset(x, size.height - 20), bgPaint);

    if (currentLevel >= tier.from) {
      final ratio = ((currentLevel - tier.from) /
              (tier.to - tier.from == 0 ? 1 : tier.to - tier.from))
          .clamp(0.0, 1.0);
      final fillTop = size.height - 20 - (size.height - 40) * ratio;
      final fillPaint = Paint()
        ..color = tier.color
        ..strokeWidth = 2.5;
      canvas.drawLine(Offset(x, size.height - 20), Offset(x, fillTop), fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FloorConnectorPainter oldDelegate) =>
      oldDelegate.currentLevel != currentLevel ||
      oldDelegate.tier != tier ||
      oldDelegate.nodeCount != nodeCount;
}
