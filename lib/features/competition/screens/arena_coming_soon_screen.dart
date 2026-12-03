import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../auth/providers/auth_provider.dart';
import '../../navigation/screens/main_nav_shell.dart';

class ArenaComingSoonScreen extends ConsumerStatefulWidget {
  final VoidCallback? onTrainToBeReady;

  const ArenaComingSoonScreen({
    super.key,
    this.onTrainToBeReady,
  });

  @override
  ConsumerState<ArenaComingSoonScreen> createState() =>
      _ArenaComingSoonScreenState();
}

class _ArenaComingSoonScreenState extends ConsumerState<ArenaComingSoonScreen> {
  bool _isUpdatingPreference = false;
  bool? _optimisticWaitlist;

  Future<void> _toggleWaitlist(bool value) async {
    if (_isUpdatingPreference) return;
    HapticFeedback.selectionClick();
    final previous =
        _optimisticWaitlist ?? ref.read(authNotifierProvider).user?.arenaWaitlist ?? false;

    setState(() {
      _isUpdatingPreference = true;
      _optimisticWaitlist = value;
    });

    try {
      final saved = await ref
          .read(authNotifierProvider.notifier)
          .updateArenaWaitlist(value);
      if (!mounted) return;
      setState(() {
        _optimisticWaitlist = saved;
        _isUpdatingPreference = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _optimisticWaitlist = previous;
        _isUpdatingPreference = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your preference right now. Please try again.'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _handleTrainPressed() {
    if (widget.onTrainToBeReady != null) {
      widget.onTrainToBeReady!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainNavShell(initialTab: 1)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    final waitlistEnabled = _optimisticWaitlist ?? user?.arenaWaitlist ?? false;
    final reduceMotion = AppMotion.reduceMotion(context);

    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        104,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.surface1,
              borderRadius: AppSpacing.roundedLg,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: 'Arena coming soon badge',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryMuted,
                      borderRadius: AppSpacing.roundedPill,
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          AppIcons.arena,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          'COMING SOON',
                          style: AppTypography.badge.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Regional push-up and pull-up challenges are coming. We\'re building it carefully so scores are fair.',
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'WHAT\'S COMING',
                  style: AppTypography.labelSmall,
                ),
                const SizedBox(height: AppSpacing.md),
                const _ComingSoonFeatureRow(
                  icon: AppIcons.location,
                  label: 'Regional leaderboards',
                ),
                const SizedBox(height: AppSpacing.sm),
                const _ComingSoonFeatureRow(
                  icon: AppIcons.check,
                  label: 'Verified scores',
                ),
                const SizedBox(height: AppSpacing.sm),
                const _ComingSoonFeatureRow(
                  icon: AppIcons.challenge,
                  label: 'Weekly challenges',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: 'Tell me when Arena opens',
            toggled: waitlistEnabled,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.minTouchTarget,
              ),
              child: Material(
                color: AppColors.surface1,
                shape: RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                  side: const BorderSide(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile.adaptive(
                  value: waitlistEnabled,
                  onChanged: _isUpdatingPreference ? null : _toggleWaitlist,
                  activeTrackColor: AppColors.primary,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  title: Text(
                    'Tell me when Arena opens',
                    style: AppTypography.headingSmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            button: true,
            label: 'Train to be ready',
            child: PrimaryButton(
              text: 'Train to be ready',
              icon: AppIcons.training,
              onPressed: _handleTrainPressed,
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Semantics(
          header: true,
          child: Text('Arena', style: AppTypography.headingLarge),
        ),
      ),
      body: SafeArea(
        child: reduceMotion
            ? content
            : AnimatedOpacity(
                opacity: 1.0,
                duration: AppMotion.fast,
                child: content,
              ),
      ),
    );
  }
}

class _ComingSoonFeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ComingSoonFeatureRow({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(color: AppColors.border),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
