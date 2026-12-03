import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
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

  // Floors ordered top-to-bottom (99 down to 1) or bottom-to-top via reverse: true.
  // Using reverse: true puts Level 1 at the bottom and Level 99 at the top naturally.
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
    final approxOffset = (floorIdx * 240.0)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    if (AppMotion.reduceMotion(context)) {
      _scrollController.jumpTo(approxOffset);
    } else {
      _scrollController.animateTo(
        approxOffset,
        duration: AppMotion.fast,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _showNodeDetails(BuildContext context, int level, int currentXP) {
    final tier = tierForLevel(level);
    final targetXP = totalXPForLevel(level);
    final remaining = (targetXP - currentXP).clamp(0, targetXP);
    final etaDays = estimateDaysToLevel(level, currentXP, widget.avgXpPerDay);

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
                  TierCrestWidget(level: level, size: 48),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Level $level — ${tier.rank} ${tier.name}',
                          style: AppTypography.headingMedium,
                        ),
                        Text(
                          'Tier reward: ${tier.rewardTitle}',
                          style: AppTypography.bodySmall.copyWith(
                            color: tier.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Total XP required: $targetXP XP', style: AppTypography.bodyMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                remaining == 0
                    ? 'Unlocked!'
                    : '$remaining XP remaining${etaDays != null ? ' • about $etaDays days at your pace' : ''}',
                style: AppTypography.bodySmall,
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

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Ascension Path', style: AppTypography.headingLarge),
        actions: [
          TextButton.icon(
            onPressed: _jumpToCurrent,
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: const Text('Jump to me'),
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                reverse: true,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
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
            // Mini-map scrubber on right edge
            SizedBox(
              width: 36,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _floors.reversed.map((t) {
                  final isCurrent = t.rank == currentTier.rank;
                  return InkWell(
                    onTap: () {
                      final idx = _floors.indexOf(t);
                      if (_scrollController.hasClients) {
                        _scrollController.jumpTo(
                          (idx * 240.0).clamp(
                            0.0,
                            _scrollController.position.maxScrollExtent,
                          ),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Container(
                        width: isCurrent ? 18 : 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: isCurrent
                              ? t.color
                              : t.color.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(5),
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

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface1,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(
          color: currentLevel >= tier.from && currentLevel <= tier.to
              ? tier.color
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TierCrestWidget(level: tier.from, size: 36),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tier.rank} • ${tier.name}',
                      style: AppTypography.headingSmall.copyWith(
                        color: tier.color,
                      ),
                    ),
                    Text(
                      'Levels ${tier.from}–${tier.to} • Reward: ${tier.rewardTitle}',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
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
                return InkWell(
                  onTap: () => onTapNode(lvl),
                  borderRadius: AppSpacing.roundedMd,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTouchTarget,
                    ),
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
                          child: Text(
                            milestone
                                ? 'Level $lvl (Milestone)'
                                : 'Level $lvl',
                            style: AppTypography.bodyMedium.copyWith(
                              color: state == AscensionNodeState.locked
                                  ? AppColors.textMuted
                                  : AppColors.textPrimary,
                              fontWeight: state == AscensionNodeState.current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          '${totalXPForLevel(lvl)} XP',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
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
        return Container(
          width: size + 6,
          height: size + 6,
          decoration: BoxDecoration(
            color: tierColor.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(color: tierColor, width: 2.5),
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
      oldDelegate.currentLevel != currentLevel;
}
