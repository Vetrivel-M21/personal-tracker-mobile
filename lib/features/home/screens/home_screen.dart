import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/exp_bar.dart';
import '../../auth/providers/auth_provider.dart';
import '../../habits/providers/habits_provider.dart';
import '../../path/models/ascension_models.dart';
import '../../path/widgets/tier_crest_painter.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/screens/hunter_quest_screen.dart';
import '../../system/utils/quest_navigation.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.user;
    final habitsState = ref.watch(habitsNotifierProvider);
    final hunterState = ref.watch(hunterNotifierProvider);

    final xp = user?.xp ?? 0;
    final level = levelFromXP(xp);
    final tier = tierForLevel(level);
    final xpInto = user?.xpIntoLevel ?? (xp - totalXPForLevel(level));
    final xpNext = user?.xpForNextLevel ?? totalXPForLevel(level + 1);

    final quest = hunterState.todayQuest;
    final questTitle = quest?.title ?? 'Today\'s Trial';
    final exerciseCount = quest?.items.length ?? 0;
    final estMinutes = (exerciseCount * 7).clamp(10, 60);
    final rewardXP = quest?.rewardXp ?? (100 + level * 10);
    final status = quest?.status ?? 'pending';

    final String primaryCtaText;
    if (status == 'completed') {
      primaryCtaText = 'TRIAL CLEARED (+$rewardXP XP)';
    } else if (quest != null && quest.allItemsFinished) {
      primaryCtaText = 'CLAIM REWARDS (+$rewardXP XP)';
    } else if (status == 'in_progress') {
      primaryCtaText = 'CONTINUE TRAINING';
    } else if (status == 'failed') {
      primaryCtaText = 'REVIEW TRIAL';
    } else {
      primaryCtaText = 'BEGIN TRIAL';
    }

    final streak = habitsState.streakStats.currentStreak;
    final shields = habitsState.streakStats.shieldsRemaining;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            104,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Block 1: Compact Header (Crest, Lv n - Rank Name, XP bar)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: AppSpacing.roundedLg,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        TierCrestWidget(level: level, size: 42),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Lv $level - ${tier.rank} ${tier.name}',
                            style: AppTypography.headingMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ExpBar(xpIntoLevel: xpInto, xpForNextLevel: xpNext),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Block 2: Hero Today's Quest Card (ONE primary button)
              Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: AppSpacing.roundedLg,
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      questTitle,
                      style: AppTypography.headingLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (quest != null && quest.isPlanLinked) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 13, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'ACTIVE PLAN • ${quest.linkedDayName ?? quest.title}',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      exerciseCount > 0
                          ? '$exerciseCount exercises • ~$estMinutes min • +$rewardXP XP'
                          : 'Daily trial ready • +$rewardXP XP',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    PrimaryButton(
                      text: primaryCtaText,
                      icon: status == 'completed'
                          ? AppIcons.check
                          : AppIcons.challenge,
                      onPressed: () {
                        if (quest != null &&
                            quest.isPlanLinked &&
                            status != 'completed' &&
                            status != 'failed' &&
                            !quest.allItemsFinished) {
                          openTodayTrainingSession(context, ref, quest: quest);
                        } else {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HunterQuestScreen(),
                            ),
                          );
                        }
                      },
                    ),
                    if (quest != null && status != 'completed') ...[
                      const SizedBox(height: AppSpacing.xs),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const HunterQuestScreen(),
                            ),
                          );
                        },
                        child: const Text('View Trial Details'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // Block 3: Week Strip (7 day dots, streak flame, shields)
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: AppSpacing.roundedLg,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(AppIcons.flame,
                                size: 18, color: AppColors.gold),
                            const SizedBox(width: 6),
                            Text(
                              '$streak day streak',
                              style: AppTypography.headingSmall,
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            const Icon(Icons.shield_outlined,
                                size: 16, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              '$shields shields',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _WeekDotsStrip(todayCompleted: status == 'completed'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Below the fold: Next on the path (next 3 levels)
              Text('NEXT ON THE PATH', style: AppTypography.labelSmall),
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.surface1,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: List.generate(3, (i) {
                    final targetLvl = (level + 1 + i).clamp(1, 99);
                    final t = tierForLevel(targetLvl);
                    final rem = (totalXPForLevel(targetLvl) - xp)
                        .clamp(0, totalXPForLevel(targetLvl));
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          TierCrestWidget(level: targetLvl, size: 28),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              'Level $targetLvl (${t.rank} ${t.name})',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                          Text(
                            '$rem XP',
                            style: AppTypography.labelSmall,
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekDotsStrip extends StatelessWidget {
  final bool todayCompleted;

  const _WeekDotsStrip({required this.todayCompleted});

  @override
  Widget build(BuildContext context) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayWd = DateTime.now().weekday; // 1..7

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (idx) {
        final wd = idx + 1;
        final isToday = wd == todayWd;
        final isDone = isToday && todayCompleted;
        final isPast = wd < todayWd;

        Color bg = AppColors.surface2;
        Color border = AppColors.border;
        if (isDone) {
          bg = AppColors.success;
          border = AppColors.success;
        } else if (isToday) {
          bg = AppColors.primaryMuted;
          border = AppColors.primary;
        } else if (isPast) {
          bg = AppColors.surface2;
          border = AppColors.borderStrong;
        }

        return Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: border, width: isToday ? 2 : 1),
              ),
              child: isDone
                  ? const Icon(AppIcons.check, size: 14, color: AppColors.bgMain)
                  : null,
            ),
            const SizedBox(height: 4),
            Text(labels[idx], style: AppTypography.labelSmall),
          ],
        );
      }),
    );
  }
}
