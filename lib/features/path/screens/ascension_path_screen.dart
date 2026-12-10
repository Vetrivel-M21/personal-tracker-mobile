import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/athletic_header.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/level_badge.dart';
import '../../../widgets/rank_badge.dart';
import '../../../widgets/xp_progress_ring.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/ascension_models.dart';
import '../widgets/ascension_floor_card.dart';
import '../widgets/ascension_node_sheet.dart';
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
  final GlobalKey _viewportKey = GlobalKey();
  final GlobalKey _currentNodeKey = GlobalKey();

  // Tower ordered top-to-bottom: Floor 99 (Monarch) at top, Floor 1 at bottom.
  late final List<AscensionTier> _towerFloors =
      kAscensionTiers.reversed.toList();
  late final List<GlobalKey> _floorKeys =
      List.generate(kAscensionTiers.length, (_) => GlobalKey());

  bool _showJumpButton = false;
  bool _currentFloorAboveViewport = false;
  int _lastCurrentLevel = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScrollChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _jumpToCurrent(instant: true);
      _updateJumpButtonVisibility();
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScrollChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScrollChanged() => _updateJumpButtonVisibility();

  int _towerIndexForLevel(int level) {
    final idx = _towerFloors.indexWhere(
      (t) => level >= t.from && level <= t.to,
    );
    return idx >= 0 ? idx : _towerFloors.length - 1;
  }

  void _scrollToFloorIndex(int towerIdx, {bool instant = false}) {
    if (towerIdx < 0 || towerIdx >= _floorKeys.length) return;
    final ctx = _floorKeys[towerIdx].currentContext;
    if (ctx == null) return;
    final reduce = instant || AppMotion.reduceMotion(context);
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.35,
      duration: reduce ? Duration.zero : AppMotion.standard,
      curve: Curves.easeOutCubic,
    );
  }

  void _jumpToCurrent({bool instant = false}) {
    final xp = ref.read(authNotifierProvider).user?.xp ?? 0;
    final currentLevel = levelFromXP(xp);
    _lastCurrentLevel = currentLevel;
    final nodeCtx = _currentNodeKey.currentContext;
    if (nodeCtx != null) {
      final reduce = instant || AppMotion.reduceMotion(context);
      Scrollable.ensureVisible(
        nodeCtx,
        alignment: 0.45,
        duration: reduce ? Duration.zero : AppMotion.standard,
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _scrollToFloorIndex(_towerIndexForLevel(currentLevel), instant: instant);
  }

  void _updateJumpButtonVisibility() {
    if (!mounted) return;
    final viewportCtx = _viewportKey.currentContext;
    if (viewportCtx == null) return;
    final viewportBox = viewportCtx.findRenderObject() as RenderBox?;
    if (viewportBox == null || !viewportBox.hasSize) return;

    final floorIdx = _towerIndexForLevel(_lastCurrentLevel);
    final targetCtx =
        _currentNodeKey.currentContext ?? _floorKeys[floorIdx].currentContext;
    if (targetCtx == null) return;
    final targetBox = targetCtx.findRenderObject() as RenderBox?;
    if (targetBox == null || !targetBox.hasSize) return;

    final targetTopLeft =
        targetBox.localToGlobal(Offset.zero, ancestor: viewportBox);
    final targetTop = targetTopLeft.dy;
    final targetBottom = targetTop + targetBox.size.height;
    final viewportHeight = viewportBox.size.height;

    final visibleTop = targetTop.clamp(0.0, viewportHeight);
    final visibleBottom = targetBottom.clamp(0.0, viewportHeight);
    final visibleHeight =
        (visibleBottom - visibleTop).clamp(0.0, viewportHeight);
    final isAway = visibleHeight < AppSpacing.minTouchTarget * 0.5;
    final isAbove = targetBottom < 0;

    if (isAway != _showJumpButton || isAbove != _currentFloorAboveViewport) {
      setState(() {
        _showJumpButton = isAway;
        _currentFloorAboveViewport = isAbove;
      });
    }
  }

  void _showNodeDetails(BuildContext context, int level, int currentXP) {
    HapticFeedback.selectionClick();
    final tier = tierForLevel(level);
    final currentLevel = levelFromXP(currentXP);
    final targetXP = totalXPForLevel(level);
    final remaining = (targetXP - currentXP).clamp(0, targetXP);
    final etaDays = estimateDaysToLevel(level, currentXP, widget.avgXpPerDay);
    final progress =
        targetXP > 0 ? (currentXP / targetXP).clamp(0.0, 1.0) : 1.0;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface3,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
      ),
      builder: (_) => AscensionNodeSheet(
        level: level,
        tier: tier,
        currentXP: currentXP,
        targetXP: targetXP,
        remainingXP: remaining,
        etaDays: etaDays,
        progress: progress,
        isUnlocked: level <= currentLevel,
        isCurrent: level == currentLevel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    final currentXP = user?.xp ?? 0;
    final currentLevel = levelFromXP(currentXP);
    _lastCurrentLevel = currentLevel;
    final currentTier = tierForLevel(currentLevel);
    final currentTierIndex = kAscensionTiers.indexOf(currentTier);
    final nextTier =
        currentTierIndex >= 0 && currentTierIndex < kAscensionTiers.length - 1
            ? kAscensionTiers[currentTierIndex + 1]
            : null;
    final canPop = Navigator.canPop(context);
    final bottomReserve = canPop
        ? AppSpacing.bottomNavClearance
        : AppSpacing.bottomNavClearance + AppSpacing.md;
    final reduce = AppMotion.reduceMotion(context);

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        bottom: canPop,
        child: Stack(
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      if (canPop) ...[
                        _BackIconButton(onTap: () => Navigator.of(context).pop()),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Expanded(
                        child: AthleticHeader(
                          padding: EdgeInsets.zero,
                          eyebrow: 'TOWER OF TRIALS',
                          title: 'Ascension Path',
                          trailing: RankBadge(rank: currentTier.rank),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                  child: _StickyTowerHeader(
                    currentLevel: currentLevel,
                    currentXP: currentXP,
                    currentTier: currentTier,
                    nextTier: nextTier,
                    avgXpPerDay: widget.avgXpPerDay,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                Expanded(
                  key: _viewportKey,
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.sm,
                            AppSpacing.xs,
                            bottomReserve,
                          ),
                          child: Column(
                            children: [
                              for (int i = 0; i < _towerFloors.length; i++) ...[
                                AscensionFloorCard(
                                  key: _floorKeys[i],
                                  tier: _towerFloors[i],
                                  currentLevel: currentLevel,
                                  currentXP: currentXP,
                                  currentNodeKey: currentLevel >=
                                              _towerFloors[i].from &&
                                          currentLevel <= _towerFloors[i].to
                                      ? _currentNodeKey
                                      : null,
                                  onTapNode: (lvl) => _showNodeDetails(
                                    context,
                                    lvl,
                                    currentXP,
                                  ),
                                ),
                                if (i < _towerFloors.length - 1)
                                  InterFloorSpine(
                                    upperTier: _towerFloors[i],
                                    lowerTier: _towerFloors[i + 1],
                                    currentLevel: currentLevel,
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      TowerRankRail(
                        floorsTopToBottom: _towerFloors,
                        currentLevel: currentLevel,
                        currentTier: currentTier,
                        onSelectFloor: (towerIdx) {
                          HapticFeedback.selectionClick();
                          _scrollToFloorIndex(towerIdx);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            Positioned(
              left: 0,
              right: AppSpacing.minTouchTarget,
              bottom: canPop
                  ? AppSpacing.lg
                  : AppSpacing.bottomNavClearance - AppSpacing.sm,
              child: IgnorePointer(
                ignoring: !_showJumpButton,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _showJumpButton ? 1.0 : 0.0,
                    duration: reduce ? Duration.zero : AppMotion.fast,
                    child: AnimatedSlide(
                      offset: _showJumpButton
                          ? Offset.zero
                          : const Offset(0, 0.35),
                      duration: reduce ? Duration.zero : AppMotion.standard,
                      curve: Curves.easeOutCubic,
                      child: AppPressable(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          _jumpToCurrent();
                        },
                        child: Material(
                          color: AppColors.surface3,
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedFull,
                            side: const BorderSide(
                              color: AppColors.cyanActionBorder,
                              width: 1.5,
                            ),
                          ),
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              _jumpToCurrent();
                            },
                            borderRadius: AppSpacing.roundedFull,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppSpacing.minTouchTarget,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _currentFloorAboveViewport
                                          ? AppIcons.arrowUpward
                                          : AppIcons.myLocation,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        'Jump to my level',
                                        style: AppTypography.button.copyWith(
                                          color: AppColors.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackIconButton extends StatelessWidget {
  final VoidCallback onTap;

  const _BackIconButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: Material(
        color: AppColors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedMd,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.roundedMd,
          child: const SizedBox(
            width: AppSpacing.minTouchTarget,
            height: AppSpacing.minTouchTarget,
            child: Icon(
              AppIcons.arrowBack,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _StickyTowerHeader extends StatelessWidget {
  final int currentLevel;
  final int currentXP;
  final AscensionTier currentTier;
  final AscensionTier? nextTier;
  final double avgXpPerDay;

  const _StickyTowerHeader({
    required this.currentLevel,
    required this.currentXP,
    required this.currentTier,
    required this.nextTier,
    required this.avgXpPerDay,
  });

  @override
  Widget build(BuildContext context) {
    final isMax = currentLevel >= 99;
    final levelStartXP = totalXPForLevel(currentLevel);
    final nextLevelXP = totalXPForLevel((currentLevel + 1).clamp(1, 99));
    final span = (nextLevelXP - levelStartXP).clamp(1, 999999);
    final into = isMax ? span : (currentXP - levelStartXP).clamp(0, span);
    final progress = isMax ? 1.0 : (into / span).clamp(0.0, 1.0);
    final xpToNext =
        isMax ? 0 : (nextLevelXP - currentXP).clamp(0, nextLevelXP);
    final isNearLevelUp = !isMax && progress >= 0.80;
    final nextRankEta = nextTier != null
        ? estimateDaysToLevel(nextTier!.from, currentXP, avgXpPerDay)
        : null;

    return HudPanel(
      useHeroGradient: true,
      showBrackets: true,
      bracketColor: currentTier.color.withValues(alpha: 0.75),
      borderColor: currentTier.color.withValues(alpha: 0.55),
      earnedGlowColor: isNearLevelUp ? currentTier.color : null,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              XpProgressRing(
                progress: progress,
                size: AppSpacing.avatarLg,
                strokeWidth: AppSpacing.progressBarThin,
                progressColor: currentTier.color,
                secondaryColor: AppColors.primary,
                showEarnedGlow: isNearLevelUp,
                center: TierCrestWidget(
                  level: currentLevel,
                  size: AppSpacing.crestSizeSm,
                  isCurrent: true,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        LevelBadge(level: currentLevel),
                        Text(
                          currentTier.name,
                          style: AppTypography.headingSmall.copyWith(
                            color: currentTier.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      isMax
                          ? 'Shadow Monarch • Max Floor Reached'
                          : '$xpToNext XP to Level ${currentLevel + 1}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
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
              value: progress,
              minHeight: AppSpacing.progressBarThin,
              backgroundColor: AppColors.bgMain,
              valueColor: AlwaysStoppedAnimation<Color>(currentTier.color),
            ),
          ),
          if (nextTier != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'NEXT TIER: ${nextTier!.rank} • ${nextTier!.name}',
                    style: AppTypography.hudTag.copyWith(
                      color: nextTier!.color,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  nextRankEta != null
                      ? '~$nextRankEta d'
                      : 'Lv. ${nextTier!.from}',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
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
