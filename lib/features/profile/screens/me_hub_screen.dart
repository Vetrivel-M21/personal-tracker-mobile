import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../calisthenics/screens/calisthenics_screen.dart';
import '../../community/screens/community_screen.dart';
import '../../habits/screens/habits_screen.dart';
import '../../sharing/screens/invite_stats_screen.dart';
import '../../tools/screens/focus_tools_screen.dart';
import '../../workouts/screens/plan_settings_screen.dart';
import 'profile_screen.dart';

class MeHubScreen extends StatelessWidget {
  const MeHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Me', style: AppTypography.headingLarge),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            104,
          ),
          children: [
            _MeMenuTile(
              icon: AppIcons.profile,
              title: 'Profile & Account',
              subtitle: 'Identity, stats, export & account controls',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _MeMenuTile(
              icon: AppIcons.training,
              title: 'Plan & Awakening Settings',
              subtitle: 'Update fitness profile or regenerate plan',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PlanSettingsScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _MeMenuTile(
              icon: AppIcons.flame,
              title: 'Habits',
              subtitle: 'Daily habits, streaks & streak shields',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HabitsScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _MeMenuTile(
              icon: AppIcons.timer,
              title: 'Focus & Tools',
              subtitle: 'Pomodoro timer and focus sessions',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FocusToolsScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _MeMenuTile(
              icon: AppIcons.target,
              title: 'Calisthenics Skill Tree',
              subtitle: 'Progressive bodyweight milestones',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CalisthenicsScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _MeMenuTile(
              icon: AppIcons.share,
              title: 'Squad & Invites',
              subtitle: 'Share your card and invite friends',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const InviteStatsScreen()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _MeMenuTile(
              icon: AppIcons.squad,
              title: 'Community',
              subtitle: 'Explore athletes and give kudos',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CommunityScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MeMenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _MeMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface1,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedMd,
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.roundedMd,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: AppSpacing.roundedSm,
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.headingSmall),
                      Text(subtitle, style: AppTypography.bodySmall),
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
          ),
        ),
      ),
    );
  }
}
