import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/feature_flags_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/providers/auth_provider.dart';
import '../../competition/screens/arena_coming_soon_screen.dart';
import '../../competition/screens/leaderboard_screen.dart';
import '../../competition/screens/submit_attempt_screen.dart';
import '../../home/screens/home_screen.dart';
import '../../onboarding/screens/location_setup_screen.dart';
import '../../path/screens/ascension_path_screen.dart';
import '../../profile/screens/me_hub_screen.dart';
import '../../system/models/level_up_event.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/widgets/level_up_overlay.dart';
import '../../system/widgets/system_feedback_overlay.dart';
import '../../training/screens/training_hub_screen.dart';

class _NavBarItem {
  final IconData icon;
  final String label;

  const _NavBarItem({
    required this.icon,
    required this.label,
  });
}

class MainNavShell extends ConsumerStatefulWidget {
  final int initialTab;

  const MainNavShell({super.key, this.initialTab = 0});

  @override
  ConsumerState<MainNavShell> createState() => _MainNavShellState();
}

class _MainNavShellState extends ConsumerState<MainNavShell> {
  late int _currentIndex;
  bool _arenaLocationPrompted = false;
  bool _isShowingLevelUpDialog = false;

  // 5 tabs: Home | Plan | Path | Arena | Me
  static const _tabs = [
    _NavBarItem(icon: AppIcons.home, label: 'Home'),
    _NavBarItem(icon: AppIcons.training, label: 'Plan'),
    _NavBarItem(icon: AppIcons.target, label: 'Path'),
    _NavBarItem(icon: AppIcons.arena, label: 'Arena'),
    _NavBarItem(icon: AppIcons.profile, label: 'Me'),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab.clamp(0, _tabs.length - 1);
  }

  void _selectTab(int index, {required bool competitionEnabled}) {
    if (_currentIndex != index) {
      HapticFeedback.lightImpact();
      setState(() => _currentIndex = index);
    }
    if (index == 3 && competitionEnabled && !_arenaLocationPrompted) {
      final hasLocation =
          ref.read(authNotifierProvider).user?.hasLocation ?? false;
      if (!hasLocation) {
        _arenaLocationPrompted = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const LocationSetupScreen(isModal: true),
            ),
          );
        });
      }
    }
  }

  void _openChallenge() {
    if (!ref.read(featureFlagsProvider).competition) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SubmitAttemptScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<LevelUpEvent?>(
      hunterNotifierProvider.select((s) => s.pendingLevelUp),
      (previous, next) {
        if (next != null && !_isShowingLevelUpDialog && mounted) {
          _isShowingLevelUpDialog = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) {
              _isShowingLevelUpDialog = false;
              return;
            }
            LevelUpOverlay.show(
              context,
              event: next,
              onContinue: () {
                _isShowingLevelUpDialog = false;
                ref.read(hunterNotifierProvider.notifier).clearLevelUp();
              },
            );
          });
        }
      },
    );

    final flags = ref.watch(featureFlagsProvider);
    final competitionEnabled = flags.competition;

    final screens = [
      const HomeScreen(),
      const TrainingHubScreen(),
      const AscensionPathScreen(),
      competitionEnabled
          ? const LeaderboardScreen()
          : ArenaComingSoonScreen(
              onTrainToBeReady: () => _selectTab(
                1,
                competitionEnabled: competitionEnabled,
              ),
            ),
      const MeHubScreen(),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: screens,
          ),
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SystemFeedbackOverlay(),
          ),
        ],
      ),
      bottomNavigationBar: _buildDock(competitionEnabled: competitionEnabled),
    );
  }

  Widget _buildDock({required bool competitionEnabled}) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            color: AppColors.surface2,
            borderRadius: AppSpacing.roundedXl,
            border: Border.all(color: AppColors.border, width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Row(
            children: [
              _buildTabItem(0, _tabs[0], competitionEnabled: competitionEnabled),
              _buildTabItem(1, _tabs[1], competitionEnabled: competitionEnabled),
              if (competitionEnabled) _buildCenterChallengeButton(),
              _buildTabItem(2, _tabs[2], competitionEnabled: competitionEnabled),
              _buildTabItem(3, _tabs[3], competitionEnabled: competitionEnabled),
              _buildTabItem(4, _tabs[4], competitionEnabled: competitionEnabled),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem(
    int tabIndex,
    _NavBarItem item, {
    required bool competitionEnabled,
  }) {
    final isSelected = _currentIndex == tabIndex;
    final reduceMotion = AppMotion.reduceMotion(context);
    final animDuration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);

    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        child: InkWell(
          onTap: () => _selectTab(
            tabIndex,
            competitionEnabled: competitionEnabled,
          ),
          borderRadius: AppSpacing.roundedMd,
          child: AnimatedContainer(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            constraints:
                const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primaryMuted : Colors.transparent,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(
                color: isSelected
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : Colors.transparent,
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 18 : 0,
                  height: 2.5,
                  margin: const EdgeInsets.only(bottom: 3),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    borderRadius: AppSpacing.roundedFull,
                  ),
                ),
                Icon(
                  item.icon,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textMuted.withValues(alpha: 0.72),
                  size: isSelected ? 21 : 19,
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  style: AppTypography.labelSmall.copyWith(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textMuted.withValues(alpha: 0.72),
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCenterChallengeButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: AppPressable(
        onTap: _openChallenge,
        enableHaptics: false,
        child: Tooltip(
          message: 'Start Challenge',
          child: Container(
            width: 52,
            height: 52,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.45),
                width: 1.5,
              ),
              boxShadow: [AppColors.earnedGlow(AppColors.primary)],
            ),
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppColors.cyanActionGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.challenge,
                color: AppColors.onPrimary,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
