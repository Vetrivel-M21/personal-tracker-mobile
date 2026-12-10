import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../notifications/screens/notification_settings_screen.dart';
import '../../onboarding/screens/awakening_onboarding_screen.dart';
import '../../onboarding/services/onboarding_service.dart';

class PlanSettingsScreen extends ConsumerStatefulWidget {
  const PlanSettingsScreen({super.key});

  @override
  ConsumerState<PlanSettingsScreen> createState() => _PlanSettingsScreenState();
}

class _PlanSettingsScreenState extends ConsumerState<PlanSettingsScreen> {
  bool _isRegenerating = false;
  String? _statusMessage;
  bool _isError = false;

  Future<void> _handleRegenerate() async {
    setState(() {
      _isRegenerating = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final plan = await ref.read(onboardingServiceProvider).regeneratePlan();
      if (!mounted) return;
      setState(() {
        _isRegenerating = false;
        _statusMessage = 'Plan regenerated: ${plan.name}';
        _isError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRegenerating = false;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Plan Settings', style: AppTypography.headingMedium),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PrimaryButton(
                text: 'Edit Awakening Profile',
                icon: AppIcons.profile,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AwakeningOnboardingScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                text: 'Regenerate Plan (24h cooldown)',
                icon: AppIcons.refresh,
                isLoading: _isRegenerating,
                onPressed: _handleRegenerate,
              ),
              const SizedBox(height: AppSpacing.md),
              SecondaryButton(
                text: 'Training & Wakeup Reminders',
                icon: AppIcons.notifications,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationSettingsScreen(),
                    ),
                  );
                },
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _statusMessage!,
                  style: AppTypography.bodyMedium.copyWith(
                    color: _isError ? AppColors.danger : AppColors.success,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                'Not medical advice. Consult a healthcare professional before starting an exercise program.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
