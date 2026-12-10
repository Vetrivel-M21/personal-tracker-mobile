import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/athletic_header.dart';
import '../../../widgets/exp_bar.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/level_badge.dart';
import '../../../widgets/menu_action_row.dart';
import '../../../widgets/rank_badge.dart';
import '../../../widgets/stat_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../../calisthenics/screens/calisthenics_screen.dart';
import '../../community/screens/community_screen.dart';
import '../../habits/providers/habits_provider.dart';
import '../../habits/screens/habits_screen.dart';
import '../../notifications/screens/notification_settings_screen.dart';
import '../../path/models/ascension_models.dart';
import '../../sharing/screens/invite_stats_screen.dart';
import '../../system/screens/hunter_profile_screen.dart';
import '../../tools/screens/focus_tools_screen.dart';
import '../../workouts/screens/plan_settings_screen.dart';
import 'profile_screen.dart';

class MeHubScreen extends ConsumerWidget {
  const MeHubScreen({super.key});

  static String _initials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'H';
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'H';
    if (parts.length == 1) {
      final runes = parts.first.runes.take(2).toList();
      return String.fromCharCodes(runes).toUpperCase();
    }
    final first = String.fromCharCode(parts.first.runes.first);
    final last = String.fromCharCode(parts.last.runes.first);
    return '$first$last'.toUpperCase();
  }

  static String _formatCompactXp(int xp) {
    if (xp >= 100000) {
      return '${(xp / 1000).toStringAsFixed(0)}k';
    }
    if (xp >= 10000) {
      return '${(xp / 1000).toStringAsFixed(1)}k';
    }
    return '$xp';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authNotifierProvider).user;
    final habitsState = ref.watch(habitsNotifierProvider);

    final displayName =
        (user?.displayName.trim().isNotEmpty ?? false)
            ? user!.displayName.trim()
            : 'Hunter';
    final username = user?.username.trim() ?? '';
    final xp = user?.xp ?? 0;
    final level = levelFromXP(xp);
    final tier = tierForLevel(level);
    final isMaxLevel = level >= 99;
    final levelStartXp = totalXPForLevel(level);
    final nextLevelXp = totalXPForLevel((level + 1).clamp(1, 99));
    final levelSpan = (nextLevelXp - levelStartXp).clamp(1, 999999);
    final xpInto =
        isMaxLevel ? levelSpan : (xp - levelStartXp).clamp(0, levelSpan);
    final streak = habitsState.streakStats.currentStreak;
    final isMilestoneStreak = streak >= 7;

    void pushScreen(Widget screen) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => screen),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(
            bottom: AppSpacing.bottomNavClearance,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Same header style as Home
              AppStaggeredEntrance(
                index: 0,
                child: AthleticHeader(
                  eyebrow: 'ATHLETE PROFILE',
                  title: 'Me',
                  subtitle: username.isNotEmpty
                      ? '@$username • ${tier.name}'
                      : '${tier.name} Tier',
                  trailing: _HudShortcutChip(
                    onTap: () => pushScreen(const HunterProfileScreen()),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Identity Card
                    AppStaggeredEntrance(
                      index: 1,
                      child: AppPressable(
                        onTap: () => pushScreen(const ProfileScreen()),
                        child: HudPanel(
                          useHeroGradient: true,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  _InitialsAvatar(
                                    initials: _initials(displayName),
                                    accentColor: tier.color,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          style: AppTypography.headingMedium,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppSpacing.xxs),
                                        Text(
                                          '${tier.name} Tier',
                                          style: AppTypography.bodySmall
                                              .copyWith(color: tier.color),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        Wrap(
                                          spacing: AppSpacing.xs,
                                          runSpacing: AppSpacing.xs,
                                          children: [
                                            LevelBadge(level: level),
                                            RankBadge(rank: tier.rank),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    AppIcons.chevronRight,
                                    size: 18,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              ExpBar(
                                xpIntoLevel: xpInto,
                                xpForNextLevel: levelSpan,
                                label: 'ASCENSION EXP',
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // 3 Mini Stats using StatCard
                    AppStaggeredEntrance(
                      index: 2,
                      child: Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              compact: true,
                              icon: AppIcons.flame,
                              iconColor: isMilestoneStreak
                                  ? AppColors.gold
                                  : streak > 0
                                      ? AppColors.orange
                                      : AppColors.textMuted,
                              label: 'STREAK',
                              value: '${streak}d',
                              onTap: () => pushScreen(const HabitsScreen()),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: StatCard(
                              compact: true,
                              icon: AppIcons.award,
                              iconColor: AppColors.rankViolet,
                              label: 'LEVEL',
                              value: '$level',
                              onTap: () =>
                                  pushScreen(const HunterProfileScreen()),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: StatCard(
                              compact: true,
                              icon: AppIcons.sparkles,
                              iconColor: AppColors.primary,
                              label: 'TOTAL XP',
                              value: _formatCompactXp(xp),
                              onTap: () =>
                                  pushScreen(const HunterProfileScreen()),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Section 1: Training
                    AppStaggeredEntrance(
                      index: 3,
                      child: MenuSectionGroup(
                        title: 'TRAINING',
                        items: [
                          MenuActionRow(
                            icon: AppIcons.training,
                            tintColor: AppColors.primary,
                            title: 'Plan & Awakening Settings',
                            subtitle: 'Update fitness profile or regenerate plan',
                            badgeText:
                                (user?.hasActivePlan ?? false) ? 'Active' : null,
                            badgeColor: AppColors.success,
                            onTap: () =>
                                pushScreen(const PlanSettingsScreen()),
                          ),
                          MenuActionRow(
                            icon: AppIcons.target,
                            tintColor: AppColors.primary,
                            title: 'Calisthenics Skill Tree',
                            subtitle: 'Progressive bodyweight milestones',
                            onTap: () =>
                                pushScreen(const CalisthenicsScreen()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Section 2: Discipline
                    AppStaggeredEntrance(
                      index: 4,
                      child: MenuSectionGroup(
                        title: 'DISCIPLINE',
                        items: [
                          MenuActionRow(
                            icon: AppIcons.flame,
                            tintColor: isMilestoneStreak
                                ? AppColors.gold
                                : AppColors.orange,
                            title: 'Habits',
                            subtitle: 'Daily habits, streaks & streak shields',
                            badgeText: streak > 0 ? '${streak}d streak' : null,
                            badgeColor: isMilestoneStreak
                                ? AppColors.gold
                                : AppColors.orange,
                            onTap: () => pushScreen(const HabitsScreen()),
                          ),
                          MenuActionRow(
                            icon: AppIcons.timer,
                            tintColor: AppColors.primary,
                            title: 'Focus & Tools',
                            subtitle: 'Pomodoro timer and focus sessions',
                            onTap: () => pushScreen(const FocusToolsScreen()),
                          ),
                          MenuActionRow(
                            icon: AppIcons.notifications,
                            tintColor: AppColors.primary,
                            title: 'System Alerts & Reminders',
                            subtitle: 'Morning wakeup, session & streak alerts',
                            onTap: () => pushScreen(
                              const NotificationSettingsScreen(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Section 3: Social
                    AppStaggeredEntrance(
                      index: 5,
                      child: MenuSectionGroup(
                        title: 'SOCIAL',
                        items: [
                          MenuActionRow(
                            icon: AppIcons.share,
                            tintColor: AppColors.primary,
                            title: 'Squad & Invites',
                            subtitle: 'Share your card and invite friends',
                            onTap: () => pushScreen(const InviteStatsScreen()),
                          ),
                          MenuActionRow(
                            icon: AppIcons.squad,
                            tintColor: AppColors.primary,
                            title: 'Community',
                            subtitle: 'Explore athletes and give kudos',
                            onTap: () => pushScreen(const CommunityScreen()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Section 4: Account
                    AppStaggeredEntrance(
                      index: 6,
                      child: MenuSectionGroup(
                        title: 'ACCOUNT',
                        items: [
                          MenuActionRow(
                            icon: AppIcons.profile,
                            tintColor: AppColors.textSecondary,
                            title: 'Profile & Account',
                            subtitle: 'Identity, privacy, export & delete account',
                            onTap: () => pushScreen(const ProfileScreen()),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // Footer: Version & Medical Disclaimer
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Column(
                        children: [
                          Text(
                            'E-Ranker • v1.0.0',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Not medical advice. Consult a professional before starting an exercise program.',
                            style: AppTypography.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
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
}

class _HudShortcutChip extends StatelessWidget {
  final VoidCallback onTap;

  const _HudShortcutChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onTap,
      child: Material(
        color: AppColors.surface1,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedFull,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.roundedFull,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    AppIcons.shield,
                    size: 16,
                    color: AppColors.rankViolet,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'HUD',
                    style: AppTypography.badge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String initials;
  final Color accentColor;

  const _InitialsAvatar({
    required this.initials,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.avatarLg,
      height: AppSpacing.avatarLg,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accentColor.withValues(alpha: 0.14),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.6),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: AppTypography.headingMedium.copyWith(color: accentColor),
      ),
    );
  }
}
