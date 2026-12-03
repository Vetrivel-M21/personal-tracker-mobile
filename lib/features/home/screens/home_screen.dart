import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/exp_bar.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/level_badge.dart';
import '../../../widgets/rank_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../habits/providers/habits_provider.dart';
import '../../path/models/ascension_models.dart';
import '../../path/widgets/tier_crest_painter.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/screens/hunter_profile_screen.dart';
import '../../system/widgets/hunter_quest_card.dart';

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
    final status = quest?.status ?? 'pending';
    final streak = habitsState.streakStats.currentStreak;
    final shields = habitsState.streakStats.shieldsRemaining;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            await ref.read(hunterNotifierProvider.notifier).load();
            await ref.read(authNotifierProvider.notifier).checkAuthStatus();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              104,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Block 1: System Status Hero (tap to inspect Hunter HUD)
                AppStaggeredEntrance(
                  index: 0,
                  child: AppPressable(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const HunterProfileScreen(),
                        ),
                      );
                    },
                    child: HudPanel(
                      useHeroGradient: true,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              TierCrestWidget(level: level, size: 42),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'SYSTEM STATUS',
                                      style: AppTypography.hudTag,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${user?.displayName ?? 'Hunter'} • ${tier.name}',
                                      style: AppTypography.headingMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  LevelBadge(level: level),
                                  const SizedBox(height: 4),
                                  RankBadge(rank: tier.rank),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          ExpBar(
                            xpIntoLevel: xpInto,
                            xpForNextLevel: xpNext,
                            label: 'ASCENSION EXP',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Block 2: Hero Today's Trial Card (single primary CTA)
                const AppStaggeredEntrance(
                  index: 1,
                  child: HunterQuestCard(),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Block 3: Bento Discipline Strip (Streak & Shields + 7-day dots)
                AppStaggeredEntrance(
                  index: 2,
                  child: HudPanel(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _BentoMetricTile(
                                icon: AppIcons.flame,
                                iconColor: AppColors.gold,
                                value: '$streak',
                                label: 'DAY STREAK',
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _BentoMetricTile(
                                icon: Icons.shield_outlined,
                                iconColor: AppColors.textSecondary,
                                value: '$shields',
                                label: 'SHIELDS',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _WeekDotsStrip(todayCompleted: status == 'completed'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Block 4: Next on the Path (next 3 milestones)
                AppStaggeredEntrance(
                  index: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('NEXT ON THE PATH', style: AppTypography.hudTag),
                      const SizedBox(height: AppSpacing.sm),
                      HudPanel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Column(
                          children: List.generate(3, (i) {
                            final targetLvl = (level + 1 + i).clamp(1, 99);
                            final t = tierForLevel(targetLvl);
                            final rem = (totalXPForLevel(targetLvl) - xp)
                                .clamp(0, totalXPForLevel(targetLvl));
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  TierCrestWidget(level: targetLvl, size: 28),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      'Level $targetLvl • ${t.rank} ${t.name}',
                                      style: AppTypography.bodyMedium.copyWith(
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$rem XP',
                                    style: AppTypography.badge.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BentoMetricTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  const _BentoMetricTile({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: AppTypography.statNumber.copyWith(fontSize: 18),
              ),
              Text(label, style: AppTypography.hudTag),
            ],
          ),
        ],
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
      children: List.generate(7, (i) {
        final wd = i + 1;
        final isToday = wd == todayWd;
        final done = isToday && todayCompleted;
        return Column(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? AppColors.gold.withValues(alpha: 0.18)
                    : isToday
                        ? AppColors.surface3
                        : AppColors.surface2,
                border: Border.all(
                  color: done
                      ? AppColors.gold
                      : isToday
                          ? AppColors.borderStrong
                          : AppColors.borderSubtle,
                ),
              ),
              alignment: Alignment.center,
              child: done
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: AppColors.gold)
                  : Text(
                      labels[i],
                      style: AppTypography.labelSmall.copyWith(
                        color: isToday
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                      ),
                    ),
            ),
          ],
        );
      }),
    );
  }
}
