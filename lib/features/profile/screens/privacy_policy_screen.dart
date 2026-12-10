import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/hud_panel.dart';
import 'delete_account_screen.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  void _copySupportEmail(BuildContext context) {
    Clipboard.setData(const ClipboardData(text: AppConfig.supportEmail));
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Support email ${AppConfig.supportEmail} copied to clipboard',
          style: AppTypography.rawOnPrimaryBold,
        ),
        backgroundColor: AppColors.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Privacy Policy', style: AppTypography.headingMedium),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HudPanel(
                useHeroGradient: true,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'E-RANKER SYSTEM',
                      style: AppTypography.hudTag.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Privacy Policy',
                      style: AppTypography.headingLarge,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Last updated: 7 December 2026',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'E-Ranker ("we", "us") is operated by Armss InfoTech. This policy explains what data we collect, why we collect it, and your choices.',
                      style: AppTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              _SupportEmailCard(onCopy: () => _copySupportEmail(context)),
              const SizedBox(height: AppSpacing.md),

              const _PolicySection(
                title: '1. Information We Collect',
                bullets: [
                  'Account info: email address, hashed password, display name, optional Google sign-in identifier, verification codes, and date of birth for age-safety rules.',
                  'Profile & location: optional country, region, city, profile privacy, and leaderboard visibility choices. We do not track continuous GPS routes.',
                  'Fitness & progress: habits and daily condition logs (mood, energy, sleep quality, weight, notes), workout splits and set logs, training plans, daily quests, XP, level, rank, hunter stats, calisthenics skills, focus sessions, todos, and referral stats.',
                  'Device permissions: Camera is used only on-device for AI rep counting; Network is used to sync your account and progress.',
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              const _PolicySection(
                title: '2. How We Use & Share Data',
                bullets: [
                  'Operate your account, sync progress across devices, generate training plans/quests, and run leaderboards according to your privacy settings.',
                  'We do not sell your personal data, do not use your fitness logs for third-party advertising, and do not access your contacts or calendar.',
                  'Data is shared only with hosting infrastructure providers, Google (if you choose Google Sign-In), or authorities when required by law.',
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              HudPanel(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3. Retention, Rights & Account Deletion',
                      style: AppTypography.headingSmall.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Account and synced data are retained while your account is active. You can permanently delete your account in the app or email ${AppConfig.supportEmail}. Requests are processed within 30 days.',
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppPressable(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DeleteAccountScreen(),
                          ),
                        );
                      },
                      child: Container(
                        constraints: const BoxConstraints(
                          minHeight: AppSpacing.minTouchTarget,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dangerMuted,
                          borderRadius: AppSpacing.roundedMd,
                          border: Border.all(
                            color: AppColors.danger.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              AppIcons.delete,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                'Go to Delete Account',
                                style: AppTypography.button.copyWith(
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                            const Icon(
                              AppIcons.chevronRight,
                              size: 18,
                              color: AppColors.danger,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              const _PolicySection(
                title: '4. Children\'s Privacy & Security',
                bullets: [
                  'E-Ranker is not directed at children under 13 (or the minimum age in your country). Contact ${AppConfig.supportEmail} if you believe a child created an account.',
                  'We protect data using hashed passwords, authenticated API tokens, and HTTPS.',
                  'Your data may be processed on servers in India.',
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportEmailCard extends StatelessWidget {
  final VoidCallback onCopy;

  const _SupportEmailCard({required this.onCopy});

  @override
  Widget build(BuildContext context) {
    return AppPressable(
      onTap: onCopy,
      child: HudPanel(
        padding: const EdgeInsets.all(AppSpacing.md),
        borderColor: AppColors.primary.withValues(alpha: 0.35),
        child: Row(
          children: [
            Container(
              width: AppSpacing.iconBoxMd,
              height: AppSpacing.iconBoxMd,
              decoration: BoxDecoration(
                color: AppColors.primaryMuted,
                borderRadius: AppSpacing.roundedSm,
              ),
              child: const Icon(
                AppIcons.info,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PRIVACY & SUPPORT EMAIL',
                    style: AppTypography.hudTag,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    AppConfig.supportEmail,
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              AppIcons.copy,
              size: 18,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String title;
  final List<String> bullets;

  const _PolicySection({
    required this.title,
    required this.bullets,
  });

  @override
  Widget build(BuildContext context) {
    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.headingSmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (int i = 0; i < bullets.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.primary,
                  ),
                ),
                Expanded(
                  child: Text(
                    bullets[i],
                    style: AppTypography.bodyMedium,
                  ),
                ),
              ],
            ),
            if (i < bullets.length - 1) const SizedBox(height: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
