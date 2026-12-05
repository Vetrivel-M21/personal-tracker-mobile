import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../auth/providers/auth_provider.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirmController = TextEditingController();
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  void _copySupportEmail() {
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

  Future<void> _confirmAndDelete({required bool hasPassword}) async {
    final input = _confirmController.text.trim();
    if (hasPassword && input.isEmpty) {
      setState(() => _errorMessage = 'Please enter your current password.');
      return;
    }
    if (!hasPassword && input != 'DELETE') {
      setState(() => _errorMessage = 'Please type DELETE to confirm.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface3,
        shape: RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedLg,
          side: const BorderSide(color: AppColors.borderStrong),
        ),
        title: Text(
          'Permanently Delete Account?',
          style: AppTypography.headingMedium,
        ),
        content: Text(
          'This action cannot be undone. All habits, workout logs, XP, rank, and active sessions will be permanently deleted.',
          style: AppTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    final err = await ref.read(authNotifierProvider.notifier).deleteAccount(
          password: hasPassword ? input : '',
        );

    if (!mounted) return;

    if (err == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your account has been permanently deleted.'),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }

    setState(() {
      _isDeleting = false;
      _errorMessage = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authNotifierProvider).user;
    final hasPassword = user?.hasPassword ?? true;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('Delete Account', style: AppTypography.headingMedium),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HudPanel(
                borderColor: AppColors.danger.withValues(alpha: 0.45),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: AppSpacing.iconBoxMd,
                          height: AppSpacing.iconBoxMd,
                          decoration: BoxDecoration(
                            color: AppColors.dangerMuted,
                            borderRadius: AppSpacing.roundedSm,
                          ),
                          child: const Icon(
                            AppIcons.errorOutline,
                            color: AppColors.danger,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Permanent Account Removal',
                            style: AppTypography.headingSmall.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Deleting your account immediately removes:',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const _DeleteBullet('Your profile, email, credentials, and location settings'),
                    const _DeleteBullet('All habits, daily progress logs, and streak shields'),
                    const _DeleteBullet('All workout splits, sessions, focus sessions, and todos'),
                    const _DeleteBullet('Your XP, level, rank, and active login sessions'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              HudPanel(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      hasPassword
                          ? 'CONFIRM WITH PASSWORD'
                          : 'TYPE DELETE TO CONFIRM',
                      style: AppTypography.hudTag,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      hasPassword
                          ? 'Enter your current account password to permanently delete your account.'
                          : 'Your account uses Google Sign-In. Type DELETE below to confirm permanent removal.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: _confirmController,
                      obscureText: hasPassword,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        labelText: hasPassword
                            ? 'Current Password'
                            : 'Type DELETE',
                      ),
                      onChanged: (_) {
                        if (_errorMessage != null) {
                          setState(() => _errorMessage = null);
                        }
                      },
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _errorMessage!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppPressable(
                      onTap: _isDeleting
                          ? null
                          : () => _confirmAndDelete(hasPassword: hasPassword),
                      child: SizedBox(
                        height: AppSpacing.minTouchTarget,
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            foregroundColor: AppColors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.roundedMd,
                            ),
                          ),
                          onPressed: _isDeleting
                              ? null
                              : () => _confirmAndDelete(
                                    hasPassword: hasPassword,
                                  ),
                          icon: _isDeleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.white,
                                    ),
                                  ),
                                )
                              : const Icon(AppIcons.delete, size: 18),
                          label: Text(
                            _isDeleting
                                ? 'Deleting Account...'
                                : 'Permanently Delete Account',
                            style: AppTypography.button.copyWith(
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SecondaryButton(
                      text: 'Cancel',
                      onPressed:
                          _isDeleting ? null : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              AppPressable(
                onTap: _copySupportEmail,
                child: HudPanel(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      const Icon(
                        AppIcons.info,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Need help or offline deletion?',
                              style: AppTypography.headingSmall.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              'Support: ${AppConfig.supportEmail}',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        AppIcons.copy,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteBullet extends StatelessWidget {
  final String text;

  const _DeleteBullet(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: AppTypography.bodySmall.copyWith(color: AppColors.danger),
          ),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
