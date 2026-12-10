import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../models/notification_preferences.dart';
import '../providers/notifications_provider.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  String? _feedbackMessage;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(notificationsNotifierProvider.notifier).syncAfterLogin();
      }
    });
  }

  Future<void> _pickTime({
    required String currentHHMM,
    required ValueChanged<String> onPicked,
  }) async {
    final parts = currentHHMM.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.isNotEmpty ? parts[0] : '7') ?? 7,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '30') ?? 30,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    onPicked(formatted);
  }

  Future<void> _updatePrefs(NotificationPreferences next) async {
    HapticFeedback.selectionClick();
    final ok = await ref
        .read(notificationsNotifierProvider.notifier)
        .savePreferences(next);
    if (!mounted) return;
    setState(() {
      _feedbackMessage = ok
          ? 'System alert schedule synced.'
          : 'Could not save preferences.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsNotifierProvider);
    final prefs = state.preferences;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        title: Text('System Alerts', style: AppTypography.headingMedium),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (!state.permissionGranted) ...[
              HudPanel(
                borderColor: AppColors.warning.withValues(alpha: 0.6),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'NOTIFICATION PERMISSION REQUIRED',
                      style: AppTypography.hudTag.copyWith(
                        color: AppColors.warning,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Allow E-Ranker notifications to receive morning wakeup briefings, workout reminders, and streak alerts.',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PrimaryButton(
                      text: 'ENABLE SYSTEM ALERTS',
                      icon: AppIcons.notifications,
                      onPressed: () async {
                        await ref
                            .read(notificationsNotifierProvider.notifier)
                            .requestPermissions();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            HudPanel(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'System Notifications',
                  style: AppTypography.titleMedium,
                ),
                subtitle: Text(
                  'Master toggle for Firebase push & local scheduled alerts',
                  style: AppTypography.bodySmall,
                ),
                value: prefs.pushEnabled,
                activeTrackColor: AppColors.primary,
                onChanged: (val) =>
                    _updatePrefs(prefs.copyWith(pushEnabled: val)),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            _ScheduleTile(
              title: 'Morning Wakeup Briefing',
              subtitle: 'Daily System Online reminder & trial preview',
              enabled: prefs.pushEnabled && prefs.morningWakeupEnabled,
              masterEnabled: prefs.pushEnabled,
              timeHHMM: prefs.morningWakeupTime,
              onToggle: (v) =>
                  _updatePrefs(prefs.copyWith(morningWakeupEnabled: v)),
              onPickTime: () => _pickTime(
                currentHHMM: prefs.morningWakeupTime,
                onPicked: (t) =>
                    _updatePrefs(prefs.copyWith(morningWakeupTime: t)),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            _ScheduleTile(
              title: 'Training Session Reminder',
              subtitle: 'Fires on your active split training weekdays',
              enabled: prefs.pushEnabled && prefs.workoutReminderEnabled,
              masterEnabled: prefs.pushEnabled,
              timeHHMM: prefs.workoutReminderTime,
              onToggle: (v) =>
                  _updatePrefs(prefs.copyWith(workoutReminderEnabled: v)),
              onPickTime: () => _pickTime(
                currentHHMM: prefs.workoutReminderTime,
                onPicked: (t) =>
                    _updatePrefs(prefs.copyWith(workoutReminderTime: t)),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            _ScheduleTile(
              title: 'Daily Protocols Sweep',
              subtitle: 'Reminds if scheduled habits remain uncompleted',
              enabled: prefs.pushEnabled && prefs.habitReminderEnabled,
              masterEnabled: prefs.pushEnabled,
              timeHHMM: prefs.habitReminderTime,
              onToggle: (v) =>
                  _updatePrefs(prefs.copyWith(habitReminderEnabled: v)),
              onPickTime: () => _pickTime(
                currentHHMM: prefs.habitReminderTime,
                onPicked: (t) =>
                    _updatePrefs(prefs.copyWith(habitReminderTime: t)),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            _ScheduleTile(
              title: 'Streak-at-Risk Guard',
              subtitle: 'Alerts before midnight if today has 0 logged habits',
              enabled: prefs.pushEnabled && prefs.streakAlertEnabled,
              masterEnabled: prefs.pushEnabled,
              timeHHMM: prefs.streakAlertTime,
              onToggle: (v) =>
                  _updatePrefs(prefs.copyWith(streakAlertEnabled: v)),
              onPickTime: () => _pickTime(
                currentHHMM: prefs.streakAlertTime,
                onPicked: (t) =>
                    _updatePrefs(prefs.copyWith(streakAlertTime: t)),
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            HudPanel(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Social & Kudos Alerts',
                      style: AppTypography.titleMedium,
                    ),
                    subtitle: Text(
                      'Notify when another hunter sends you kudos',
                      style: AppTypography.bodySmall,
                    ),
                    value: prefs.socialEnabled,
                    activeTrackColor: AppColors.primary,
                    onChanged: prefs.pushEnabled
                        ? (v) => _updatePrefs(prefs.copyWith(socialEnabled: v))
                        : null,
                  ),
                  const Divider(color: AppColors.borderSubtle),
                  const SizedBox(height: AppSpacing.xs),
                  Text('QUIET HOURS', style: AppTypography.hudTag),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _TimePillButton(
                          label: 'From ${prefs.quietStart}',
                          onTap: () => _pickTime(
                            currentHHMM: prefs.quietStart,
                            onPicked: (t) =>
                                _updatePrefs(prefs.copyWith(quietStart: t)),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _TimePillButton(
                          label: 'Until ${prefs.quietEnd}',
                          onTap: () => _pickTime(
                            currentHHMM: prefs.quietEnd,
                            onPicked: (t) =>
                                _updatePrefs(prefs.copyWith(quietEnd: t)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            SecondaryButton(
              text: 'SEND TEST SYSTEM ALERT',
              icon: AppIcons.sparkles,
              isLoading: state.isSaving,
              onPressed: () async {
                final msg = await ref
                    .read(notificationsNotifierProvider.notifier)
                    .sendTestAlert();
                if (!mounted) return;
                setState(() => _feedbackMessage = msg);
              },
            ),

            if (_feedbackMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _feedbackMessage!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool enabled;
  final bool masterEnabled;
  final String timeHHMM;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;

  const _ScheduleTile({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.masterEnabled,
    required this.timeHHMM,
    required this.onToggle,
    required this.onPickTime,
  });

  @override
  Widget build(BuildContext context) {
    return HudPanel(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.bodySmall),
                  ],
                ),
              ),
              Switch.adaptive(
                value: enabled,
                activeTrackColor: AppColors.primary,
                onChanged: masterEnabled ? onToggle : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: _TimePillButton(
              label: 'Time: $timeHHMM',
              onTap: enabled ? onPickTime : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimePillButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _TimePillButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedSm,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          borderRadius: AppSpacing.roundedSm,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.timer,
              size: 16,
              color: onTap != null ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: onTap != null
                    ? AppColors.textPrimary
                    : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
