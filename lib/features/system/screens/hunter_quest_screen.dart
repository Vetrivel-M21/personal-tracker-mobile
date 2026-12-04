import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/rank_badge.dart';
import '../models/hunter_models.dart';
import '../providers/hunter_provider.dart';
import '../utils/quest_navigation.dart';
import 'hunter_profile_screen.dart';

class HunterQuestScreen extends ConsumerStatefulWidget {
  const HunterQuestScreen({super.key});

  @override
  ConsumerState<HunterQuestScreen> createState() => _HunterQuestScreenState();
}

class _HunterQuestScreenState extends ConsumerState<HunterQuestScreen> {
  Timer? _countdownTimer;
  Duration _timeUntilMidnight = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateCountdown();
    _countdownTimer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateCountdown());
  }

  void _updateCountdown() {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    if (mounted) {
      setState(() {
        _timeUntilMidnight = tomorrow.difference(now);
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(hunterNotifierProvider);
    final quest = state.todayQuest;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text("TODAY'S TRIAL", style: AppTypography.headingMedium),
        actions: [
          IconButton(
            icon: const Icon(Icons.shield_outlined, color: AppColors.textPrimary),
            tooltip: 'Hunter Status',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HunterProfileScreen()),
              );
            },
          ),
        ],
      ),
      body: state.isLoading && quest == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : quest == null
              ? _buildNoQuestState()
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async =>
                      ref.read(hunterNotifierProvider.notifier).load(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppStaggeredEntrance(
                          index: 0,
                          child: _buildMissionBriefingHeader(quest),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppStaggeredEntrance(
                          index: 1,
                          child: _buildStatusBanner(quest),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppStaggeredEntrance(
                          index: 2,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('MANDATORY TRIALS',
                                  style: AppTypography.hudTag),
                              if (quest.isPlanLinked)
                                Text(
                                  'SYNCED FROM WORKOUTS',
                                  style: AppTypography.hudTag.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...quest.items.asMap().entries.map(
                              (entry) => AppStaggeredEntrance(
                                index: 3 + entry.key,
                                child: _buildQuestItemCard(quest, entry.value),
                              ),
                            ),
                        const SizedBox(height: AppSpacing.xl),
                        _buildActionSection(quest),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildMissionBriefingHeader(Quest quest) {
    final canClaim = quest.allItemsFinished && !quest.isCompleted;
    return HudPanel(
      useHeroGradient: true,
      showBrackets: true,
      bracketColor: quest.isCompleted
          ? AppColors.success.withValues(alpha: 0.65)
          : canClaim
              ? AppColors.rankViolet.withValues(alpha: 0.7)
              : AppColors.borderStrong,
      borderColor: quest.isCompleted
          ? AppColors.success.withValues(alpha: 0.45)
          : canClaim
              ? AppColors.rankViolet.withValues(alpha: 0.55)
              : AppColors.borderStrong,
      earnedGlowColor: quest.isCompleted
          ? AppColors.success
          : canClaim
              ? AppColors.rankViolet
              : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text('MISSION BRIEFING', style: AppTypography.hudTag),
                  const SizedBox(width: AppSpacing.sm),
                  RankBadge(rank: quest.rank, isEarned: quest.isCompleted),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: quest.isCompleted
                      ? AppColors.successMuted
                      : AppColors.surface3,
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(
                    color: quest.isCompleted
                        ? AppColors.success.withValues(alpha: 0.5)
                        : AppColors.borderStrong,
                  ),
                ),
                child: Text(
                  quest.status.toUpperCase().replaceAll('_', ' '),
                  style: AppTypography.hudTag.copyWith(
                    color: quest.isCompleted
                        ? AppColors.success
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(quest.title, style: AppTypography.headingLarge),
          if (quest.isPlanLinked) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.bgMain,
                      borderRadius: AppSpacing.roundedSm,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 13, color: AppColors.textSecondary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'ACTIVE PLAN • ${quest.linkedDayName ?? quest.title}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!quest.isCompleted) ...[
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    height: 36,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedSm),
                      ),
                      onPressed: () =>
                          openTodayTrainingSession(context, ref, quest: quest),
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: Text(
                        'Start Session',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            quest.description,
            style: AppTypography.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('COMPLETION REWARD', style: AppTypography.hudTag),
              Text(
                '+${quest.rewardXp} EXP',
                style: AppTypography.badge.copyWith(
                  color: AppColors.gold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(Quest quest) {
    if (quest.isCompleted) {
      return HudPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        backgroundColor: AppColors.successMuted,
        borderColor: AppColors.success.withValues(alpha: 0.45),
        earnedGlowColor: AppColors.success,
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: AppColors.success, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Trial Completed. Status parameters upgraded.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: AppColors.warning.withValues(alpha: 0.35),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: AppColors.warning, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TIME REMAINING: ${_formatDuration(_timeUntilMidnight)}',
                  style: AppTypography.monoTimer.copyWith(
                    fontSize: 13,
                    color: AppColors.warning,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Incomplete trials consume 1 streak shield or reset your streak.',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestItemCard(Quest quest, QuestItem item) {
    final isDone = item.currentCount >= item.targetCount;
    final progress = item.targetCount > 0
        ? (item.currentCount / item.targetCount).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: HudPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        borderColor: isDone
            ? AppColors.success.withValues(alpha: 0.45)
            : AppColors.border,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: AppSpacing.roundedSm,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    item.statType,
                    style: AppTypography.hudTag.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item.description,
                    style: AppTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                      color:
                          isDone ? AppColors.textMuted : AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${item.currentCount}/${item.targetCount} ${item.unit}',
                  style: AppTypography.badge.copyWith(
                    color:
                        isDone ? AppColors.success : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppSpacing.roundedFull,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.bgMain,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isDone ? AppColors.success : AppColors.primary,
                ),
              ),
            ),
            if (!quest.isCompleted && !quest.isPlanLinked) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (item.unit == 'reps') ...[
                    _buildIncrementButton(item, 5),
                    const SizedBox(width: 8),
                    _buildIncrementButton(item, 10),
                    const SizedBox(width: 8),
                  ],
                  SizedBox(
                    height: 36,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isDone ? AppColors.surface2 : AppColors.primary,
                        foregroundColor:
                            isDone ? AppColors.textMuted : AppColors.onPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedSm),
                      ),
                      onPressed: isDone
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              ref
                                  .read(hunterNotifierProvider.notifier)
                                  .updateProgress(
                                    item.id,
                                    count: item.targetCount,
                                  );
                            },
                      child: Text(isDone ? 'COMPLETE' : 'FINISH'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIncrementButton(QuestItem item, int delta) {
    return SizedBox(
      height: 36,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedSm),
        ),
        onPressed: () {
          HapticFeedback.selectionClick();
          ref
              .read(hunterNotifierProvider.notifier)
              .updateProgress(item.id, delta: delta);
        },
        child: Text('+$delta'),
      ),
    );
  }

  Widget _buildActionSection(Quest quest) {
    if (quest.isCompleted) {
      return HudPanel(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        backgroundColor: AppColors.successMuted,
        borderColor: AppColors.success.withValues(alpha: 0.5),
        earnedGlowColor: AppColors.success,
        child: Center(
          child: Text(
            'QUEST COMPLETED • REWARDS CLAIMED',
            style: AppTypography.badge.copyWith(
              color: AppColors.success,
              fontSize: 12,
            ),
          ),
        ),
      );
    }

    if (quest.allItemsFinished) {
      return AppPulse(
        active: true,
        child: PrimaryButton(
          text: 'CLAIM QUEST REWARDS (+${quest.rewardXp} EXP)',
          icon: Icons.military_tech_rounded,
          onPressed: () async {
            HapticFeedback.heavyImpact();
            final success =
                await ref.read(hunterNotifierProvider.notifier).completeQuest();
            if (success && mounted) {
              final hasPendingLevelUp =
                  ref.read(hunterNotifierProvider).pendingLevelUp != null;
              if (!hasPendingLevelUp) {
                _showQuestCelebrationDialog(quest.rewardXp);
              }
            }
          },
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PrimaryButton(
          text: "LOG TODAY'S TRAINING",
          icon: Icons.fitness_center_rounded,
          onPressed: () => openTodayTrainingSession(context, ref, quest: quest),
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          text: 'REFRESH PROGRESS',
          icon: Icons.refresh_rounded,
          onPressed: () async {
            HapticFeedback.selectionClick();
            await ref
                .read(hunterNotifierProvider.notifier)
                .refreshTodayQuest();
          },
        ),
      ],
    );
  }

  void _showQuestCelebrationDialog(int rewardXp) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface1,
          shape: RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedLg,
            side: const BorderSide(color: AppColors.gold, width: 1.5),
          ),
          title: Column(
            children: [
              const Icon(Icons.military_tech_rounded,
                  color: AppColors.gold, size: 52),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'QUEST CLEARED',
                style:
                    AppTypography.headingLarge.copyWith(color: AppColors.gold),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '+$rewardXp EXP AWARDED',
                style: AppTypography.badge.copyWith(color: AppColors.primary),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'All mandatory trials fulfilled. System awards and parameter upgrades have been applied.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatReward('STR', '+1'),
                    _buildStatReward('AGI', '+1'),
                    _buildStatReward('VIT', '+1'),
                    _buildStatReward('END', '+1'),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            PrimaryButton(
              text: 'ACCEPT REWARDS',
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatReward(String stat, String gain) {
    return Column(
      children: [
        Text(stat, style: AppTypography.hudTag),
        const SizedBox(height: 2),
        Text(
          gain,
          style: AppTypography.badge.copyWith(color: AppColors.success),
        ),
      ],
    );
  }

  Widget _buildNoQuestState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: HudPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.assignment_turned_in_outlined,
                  size: 44, color: AppColors.textMuted),
              const SizedBox(height: AppSpacing.md),
              Text('No Trial Available', style: AppTypography.headingMedium),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                text: 'Refresh',
                icon: Icons.refresh_rounded,
                onPressed: () =>
                    ref.read(hunterNotifierProvider.notifier).load(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
