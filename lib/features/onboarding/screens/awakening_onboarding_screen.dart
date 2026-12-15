import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/hud_panel.dart';
import '../../../widgets/rank_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../navigation/screens/main_nav_shell.dart';
import '../../notifications/providers/notifications_provider.dart';
import '../../path/widgets/tier_crest_painter.dart';
import '../../system/models/hunter_models.dart';
import '../../system/providers/hunter_provider.dart';
import '../../system/screens/hunter_quest_screen.dart';
import '../../workouts/providers/workouts_provider.dart';
import '../../workouts/screens/log_session_screen.dart';
import '../services/onboarding_service.dart';
import '../widgets/onboarding_plan_reveal.dart';
import 'location_setup_screen.dart';

class AwakeningOnboardingScreen extends ConsumerStatefulWidget {
  const AwakeningOnboardingScreen({super.key});

  @override
  ConsumerState<AwakeningOnboardingScreen> createState() =>
      _AwakeningOnboardingScreenState();
}

class _AwakeningOnboardingScreenState
    extends ConsumerState<AwakeningOnboardingScreen> {
  OnboardingDraft _draft = const OnboardingDraft();
  bool _loadingDraft = true;
  bool _isBusy = false;
  String? _error;
  GeneratedPlanModel? _previewPlan;
  Quest? _firstQuest;
  String _morningWakeupTime = '07:30';
  String _workoutReminderTime = '18:00';
  bool _alertsEnabledInOnboarding = false;

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;

  // Step indices:
  // 0: Identify yourself
  // 1: Body profile (height/weight, skippable)
  // 2: Age / DOB (under 13 blocked)
  // 3: Primary goal
  // 4: Experience
  // 5: Training weekdays + session minutes
  // 6: Equipment
  // 7: Location (reuses LocationSetupScreen)
  // 8: Consent card (before health/injuries)
  // 9: Integrity check (limitations & health flags)
  // 10: Red-flag caution (shown only if red flags selected)
  // 11: Calculating + Plan reveal
  // 12: Daily Awakening Trial Issued (first quest reveal)

  @override
  void initState() {
    super.initState();
    final user = ref.read(authNotifierProvider).user;
    _nameController = TextEditingController(text: user?.displayName ?? '');
    _usernameController = TextEditingController(text: user?.username ?? '');
    _initDraft();
  }

  Future<void> _initDraft() async {
    final saved = await ref.read(onboardingServiceProvider).loadDraft();
    if (!mounted) return;
    if (saved != null) {
      setState(() {
        _draft = saved;
        if (saved.displayName.isNotEmpty) {
          _nameController.text = saved.displayName;
        }
        if (saved.username.isNotEmpty) {
          _usernameController.text = saved.username;
        }
        _loadingDraft = false;
      });
    } else {
      setState(() => _loadingDraft = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _updateDraft(OnboardingDraft next) async {
    setState(() {
      _draft = next;
      _error = null;
    });
    await ref.read(onboardingServiceProvider).saveDraft(next);
  }

  int? _computeAgeFromDobString(String? dob) {
    if (dob == null || dob.isEmpty) return null;
    final parsed = DateTime.tryParse(dob);
    if (parsed == null) return null;
    final now = DateTime.now();
    var age = now.year - parsed.year;
    if (now.month < parsed.month ||
        (now.month == parsed.month && now.day < parsed.day)) {
      age--;
    }
    return age;
  }

  bool get _isUnder18 {
    final age = _computeAgeFromDobString(_draft.dateOfBirth);
    return age != null && age < 18;
  }

  String _deviceTimezone() {
    final off = DateTime.now().timeZoneOffset;
    if (off.inMinutes == 330) return 'Asia/Kolkata';
    return 'UTC';
  }

  Future<void> _handleStep0Next() async {
    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter your name.');
      return;
    }
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final user = ref.read(authNotifierProvider).user;
    if (user != null && user.needsProfileSetup) {
      final err = await ref.read(authNotifierProvider.notifier).updateIdentity(
            username: username.isEmpty ? user.username : username,
            displayName: name,
          );
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _isBusy = false;
          _error = err;
        });
        return;
      }
    }
    setState(() => _isBusy = false);
    await _updateDraft(_draft.copyWith(
      step: 1,
      displayName: name,
      username: username,
    ));
  }

  Future<void> _handleConsentContinue() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await ref.read(onboardingServiceProvider).recordConsent(version: 'v1.0');
      if (!mounted) return;
      setState(() => _isBusy = false);
      await _updateDraft(_draft.copyWith(step: 9, consentRecorded: true));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = 'Could not record consent. Please try again.';
      });
    }
  }

  Future<void> _submitProfileAndGeneratePlan() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      final service = ref.read(onboardingServiceProvider);
      await service.saveProfile(
        _draft,
        timezone: _deviceTimezone(),
        onboardingCompleted: true,
      );
      final plan = await service.generatePlanPreview();
      if (!mounted) return;
      setState(() {
        _previewPlan = plan;
        _isBusy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = 'Could not generate your plan. Please check your connection.';
      });
    }
  }

  Future<void> _acceptPlanAndContinue() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await ref.read(onboardingServiceProvider).acceptPlan();
      await ref.read(onboardingServiceProvider).clearDraft();
    } on DioException catch (e) {
      if (!mounted) return;
      final serverMsg = (e.response?.data is Map)
          ? (e.response!.data as Map)['error']?.toString()
          : null;
      setState(() {
        _isBusy = false;
        _error = serverMsg != null && serverMsg.isNotEmpty
            ? 'Could not save plan: $serverMsg'
            : 'Could not save plan. Please try again.';
      });
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = 'Could not save plan. Please try again.';
      });
      return;
    }

    // Best-effort refresh of workouts & today's quest after plan is saved.
    Quest? quest;
    try {
      await ref.read(workoutsNotifierProvider.notifier).loadWorkoutsData();
      quest =
          await ref.read(hunterNotifierProvider.notifier).refreshTodayQuest();
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _firstQuest = quest;
      _isBusy = false;
    });
    await _updateDraft(_draft.copyWith(step: 12));
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingDraft) {
      return const Scaffold(
        backgroundColor: AppColors.bgMain,
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (_draft.step > 0 && _draft.step < 12)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: AppColors.textSecondary),
                      tooltip: 'Back',
                      onPressed: _isBusy
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              final prev = _draft.step == 11 && !_draft.hasRedFlags
                                  ? 9
                                  : _draft.step - 1;
                              _updateDraft(_draft.copyWith(step: prev));
                            },
                    )
                  else
                    const SizedBox(width: 48, height: 48),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'AWAKENING PROTOCOL',
                              style: AppTypography.hudTag.copyWith(
                                color: AppColors.primary,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              '${(_draft.step + 1).toString().padLeft(2, '0')} / 13',
                              style: AppTypography.hudTag.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: AppSpacing.roundedFull,
                          child: LinearProgressIndicator(
                            value: ((_draft.step + 1) / 13).clamp(0.05, 1.0),
                            backgroundColor: AppColors.surface2,
                            color: AppColors.primary,
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: _SystemWindowFrame(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AnimatedSwitcher(
                          duration: AppMotion.reduceMotion(context)
                              ? Duration.zero
                              : AppMotion.standard,
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: KeyedSubtree(
                            key: ValueKey<int>(_draft.step),
                            child: _buildStepContent(context),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          HudPanel(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            backgroundColor: AppColors.dangerMuted,
                            borderColor: AppColors.danger.withValues(alpha: 0.6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppColors.danger,
                                  size: 18,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    _error!,
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent(BuildContext context) {
    switch (_draft.step) {
      case 0:
        return _buildStep0Identify();
      case 1:
        return _buildStep1BodyProfile();
      case 2:
        return _buildStep2Age(context);
      case 3:
        return _buildStep3Goal();
      case 4:
        return _buildStep4Experience();
      case 5:
        return _buildStep5Schedule();
      case 6:
        return _buildStep6Equipment();
      case 7:
        return _buildStep7Location();
      case 8:
        return _buildStep8Consent();
      case 9:
        return _buildStep9HealthCheck();
      case 10:
        return _buildStep10RedFlagCaution();
      case 11:
        return _buildStep11PlanReveal();
      case 12:
      default:
        return _buildStep12TrialIssued();
    }
  }

  Widget _buildStep0Identify() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(
          text:
              'AWAKENING PROTOCOL INITIATED. A new Awakened has been detected. Identify yourself.',
        ),
        const SizedBox(height: AppSpacing.xl),
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Display Name',
            hintText: 'Your name',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _usernameController,
          decoration: const InputDecoration(
            labelText: 'Username (optional)',
            hintText: 'e.g. athlete_one',
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'Continue',
          isLoading: _isBusy,
          onPressed: _handleStep0Next,
        ),
      ],
    );
  }

  Widget _buildStep1BodyProfile() {
    final isMetric = _draft.units == 'metric';
    final height = _draft.heightCm ?? 170;
    final weight = _draft.weightKg ?? 70.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Scanning body profile.'),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _ChoiceButton(
                label: 'Metric (cm / kg)',
                selected: isMetric,
                onTap: () => _updateDraft(_draft.copyWith(units: 'metric')),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ChoiceButton(
                label: 'Imperial (in / lb)',
                selected: !isMetric,
                onTap: () => _updateDraft(_draft.copyWith(units: 'imperial')),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          isMetric
              ? 'Height: $height cm'
              : 'Height: ${(height / 2.54).round()} in',
          style: AppTypography.headingSmall,
        ),
        Slider(
          value: height.toDouble().clamp(100, 250),
          min: 100,
          max: 250,
          divisions: 150,
          activeColor: AppColors.primary,
          onChanged: (v) => _updateDraft(_draft.copyWith(heightCm: v.round())),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          isMetric
              ? 'Weight: ${weight.toStringAsFixed(1)} kg'
              : 'Weight: ${(weight * 2.20462).toStringAsFixed(0)} lb',
          style: AppTypography.headingSmall,
        ),
        Slider(
          value: weight.clamp(25, 300),
          min: 25,
          max: 300,
          divisions: 275,
          activeColor: AppColors.primary,
          onChanged: (v) => _updateDraft(
            _draft.copyWith(weightKg: double.parse(v.toStringAsFixed(1))),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'Continue',
          onPressed: () => _updateDraft(_draft.copyWith(
            step: 2,
            heightCm: height,
            weightKg: weight,
          )),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: () => _updateDraft(OnboardingDraft(
            step: 2,
            displayName: _draft.displayName,
            username: _draft.username,
            units: _draft.units,
            dateOfBirth: _draft.dateOfBirth,
            primaryGoal: _draft.primaryGoal,
            experience: _draft.experience,
            trainingWeekdays: _draft.trainingWeekdays,
            sessionMinutes: _draft.sessionMinutes,
            equipment: _draft.equipment,
          )),
          child: const Text('Skip for now'),
        ),
      ],
    );
  }

  Widget _buildStep2Age(BuildContext context) {
    final dob = _draft.dateOfBirth;
    final age = _computeAgeFromDobString(dob);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Age of the Awakened?'),
        const SizedBox(height: AppSpacing.lg),
        _ChoiceButton(
          label: dob == null
              ? 'Select Date of Birth'
              : 'Date of Birth: $dob${age != null ? ' (Age $age)' : ''}',
          selected: dob != null,
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime(2000, 1, 1),
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              final iso =
                  '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              await _updateDraft(_draft.copyWith(dateOfBirth: iso));
            }
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'Continue',
          onPressed: () {
            final currentAge = _computeAgeFromDobString(_draft.dateOfBirth);
            if (currentAge == null) {
              setState(() => _error = 'Please select your date of birth.');
              return;
            }
            if (currentAge < 13) {
              setState(() => _error =
                  'You must be at least 13 years old to use this app.');
              return;
            }
            _updateDraft(_draft.copyWith(step: 3));
          },
        ),
      ],
    );
  }

  Widget _buildStep3Goal() {
    final under18 = _isUnder18;
    final goals = [
      ('muscle', 'Build Muscle'),
      ('strength', 'Get Stronger'),
      if (!under18) ('fat_loss', 'Fat Loss & Conditioning'),
      ('skills', 'Calisthenics Skills'),
      ('endurance', 'Endurance'),
      ('general', 'General Fitness'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Choose your path.'),
        const SizedBox(height: AppSpacing.lg),
        ...goals.map((g) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _ChoiceButton(
                label: g.$2,
                selected: _draft.primaryGoal == g.$1,
                onTap: () => _updateDraft(
                  _draft.copyWith(primaryGoal: g.$1, step: 4),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildStep4Experience() {
    const levels = [
      ('none', 'New to structured training'),
      ('under6m', 'Under 6 months'),
      ('m6to24', '6 to 24 months'),
      ('over2y', 'Over 2 years'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Current combat experience?'),
        const SizedBox(height: AppSpacing.lg),
        ...levels.map((l) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _ChoiceButton(
                label: l.$2,
                selected: _draft.experience == l.$1,
                onTap: () => _updateDraft(
                  _draft.copyWith(experience: l.$1, step: 5),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildStep5Schedule() {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const durations = [20, 30, 45, 60];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Which days will you train?'),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Training Days', style: AppTypography.labelSmall),
            Text(
              '${_draft.trainingWeekdays.length} selected (2–6)',
              style: AppTypography.hudTag.copyWith(color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: List.generate(7, (idx) {
            final wd = idx + 1;
            final selected = _draft.trainingWeekdays.contains(wd);
            return InkWell(
              borderRadius: AppSpacing.roundedMd,
              onTap: () {
                HapticFeedback.selectionClick();
                final next = List<int>.from(_draft.trainingWeekdays);
                if (!selected) {
                  if (next.length >= 6) return;
                  next.add(wd);
                } else {
                  if (next.length <= 2) return;
                  next.remove(wd);
                }
                next.sort();
                _updateDraft(_draft.copyWith(trainingWeekdays: next));
              },
              child: AnimatedContainer(
                duration: AppMotion.reduceMotion(context)
                    ? Duration.zero
                    : AppMotion.fast,
                constraints: const BoxConstraints(
                  minWidth: 54,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryMuted : AppColors.surface2,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(
                    color: selected ? AppColors.primary : AppColors.border,
                    width: selected ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      dayLabels[idx].toUpperCase(),
                      style: AppTypography.labelMedium.copyWith(
                        color: selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textMuted.withValues(alpha: 0.35),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Session Length', style: AppTypography.labelSmall),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: durations
              .map((m) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: _ChoiceButton(
                        label: '${m}m',
                        selected: _draft.sessionMinutes == m,
                        onTap: () =>
                            _updateDraft(_draft.copyWith(sessionMinutes: m)),
                      ),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'System Alerts Schedule (Optional)',
          style: AppTypography.labelSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: _ChoiceButton(
                label: 'Wakeup $_morningWakeupTime',
                selected: true,
                onTap: () async {
                  final parts = _morningWakeupTime.split(':');
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: int.tryParse(parts[0]) ?? 7,
                      minute: int.tryParse(parts[1]) ?? 30,
                    ),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _morningWakeupTime =
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ChoiceButton(
                label: 'Workout $_workoutReminderTime',
                selected: true,
                onTap: () async {
                  final parts = _workoutReminderTime.split(':');
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(
                      hour: int.tryParse(parts[0]) ?? 18,
                      minute: int.tryParse(parts[1]) ?? 0,
                    ),
                  );
                  if (picked != null && mounted) {
                    setState(() {
                      _workoutReminderTime =
                          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                    });
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          text: _alertsEnabledInOnboarding
              ? 'SYSTEM ALERTS ENABLED'
              : 'ENABLE SYSTEM ALERTS',
          onPressed: () async {
            final granted = await ref
                .read(notificationsNotifierProvider.notifier)
                .requestPermissions();
            if (mounted) {
              setState(() => _alertsEnabledInOnboarding = granted);
            }
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'Continue',
          onPressed: () {
            if (_draft.trainingWeekdays.length < 2 ||
                _draft.trainingWeekdays.length > 6) {
              setState(() => _error = 'Choose between 2 and 6 training days.');
              return;
            }
            final notifNotifier =
                ref.read(notificationsNotifierProvider.notifier);
            final currentPrefs =
                ref.read(notificationsNotifierProvider).preferences;
            notifNotifier.savePreferences(
              currentPrefs.copyWith(
                morningWakeupTime: _morningWakeupTime,
                workoutReminderTime: _workoutReminderTime,
              ),
            );
            _updateDraft(_draft.copyWith(step: 6));
          },
        ),
      ],
    );
  }

  Widget _buildStep6Equipment() {
    const options = [
      ('none', 'No Equipment (Bodyweight)'),
      ('home_basic', 'Home Basic (Dumbbells / Pull-up Bar)'),
      ('gym', 'Full Gym Access'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Where do you train?'),
        const SizedBox(height: AppSpacing.lg),
        ...options.map((o) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: _ChoiceButton(
                label: o.$2,
                selected: _draft.equipment == o.$1,
                onTap: () => _updateDraft(
                  _draft.copyWith(equipment: o.$1, step: 7),
                ),
              ),
            )),
      ],
    );
  }

  Widget _buildStep7Location() {
    final user = ref.watch(authNotifierProvider).user;
    final hasLoc = user?.hasLocation ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Set your territory for local rankings.'),
        const SizedBox(height: AppSpacing.md),
        Text(
          hasLoc
              ? 'Current territory: ${user!.locationDisplay}'
              : 'Optional: link your city/region to compete on local leaderboards.',
          style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: hasLoc ? 'Update Territory' : 'Set Territory',
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LocationSetupScreen(
                  isModal: true,
                  onDone: () => Navigator.of(context).pop(),
                ),
              ),
            );
            if (mounted) {
              await _updateDraft(_draft.copyWith(step: 8));
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        if (hasLoc)
          SecondaryButton(
            text: 'Continue',
            onPressed: () => _updateDraft(_draft.copyWith(step: 8)),
          )
        else
          TextButton(
            onPressed: () => _updateDraft(_draft.copyWith(step: 8)),
            child: const Text('Skip for now'),
          ),
      ],
    );
  }

  Widget _buildStep8Consent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(text: 'Before we check injuries & health'),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Purpose: Adjust your workout plan to avoid unsafe movements.\n'
          'Stored: Only selected limitation/health categories (no free text).\n'
          'Optional: You can skip or update these anytime in Settings > Plan.\n'
          'Deletion: Export or delete all data anytime from your Profile.',
          style: AppTypography.bodyMedium.copyWith(height: 1.5),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'I understand and consent',
          isLoading: _isBusy,
          onPressed: _handleConsentContinue,
        ),
      ],
    );
  }

  Widget _buildStep9HealthCheck() {
    const lims = [
      ('knee', 'Knee discomfort'),
      ('lower_back', 'Lower back sensitivity'),
      ('shoulder', 'Shoulder sensitivity'),
      ('wrist_elbow', 'Wrist / elbow sensitivity'),
      ('ankle_hip', 'Ankle / hip sensitivity'),
    ];
    const flags = [
      ('heart_bp', 'Heart / blood pressure condition'),
      ('chest_pain_dizziness', 'Chest pain or dizziness during activity'),
      ('recent_surgery_injury', 'Recent surgery or acute injury'),
      ('pregnancy_postpartum', 'Pregnancy or postpartum'),
      ('other', 'Other medical consideration'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(
          text: 'Integrity check: injuries or health issues?',
        ),
        const SizedBox(height: AppSpacing.md),
        ...lims.map((item) {
          final checked = _draft.limitations.contains(item.$1);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _SystemCheckTile(
              label: item.$2,
              selected: checked,
              accentColor: AppColors.primary,
              onTap: () {
                HapticFeedback.selectionClick();
                final next = List<String>.from(_draft.limitations);
                if (!checked) {
                  next.add(item.$1);
                } else {
                  next.remove(item.$1);
                }
                _updateDraft(_draft.copyWith(limitations: next));
              },
            ),
          );
        }),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Divider(color: AppColors.border),
        ),
        ...flags.map((item) {
          final checked = _draft.healthFlags.contains(item.$1);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: _SystemCheckTile(
              label: item.$2,
              selected: checked,
              accentColor: AppColors.gold,
              onTap: () {
                HapticFeedback.selectionClick();
                final next = List<String>.from(_draft.healthFlags);
                if (!checked) {
                  next.add(item.$1);
                } else {
                  next.remove(item.$1);
                }
                _updateDraft(_draft.copyWith(healthFlags: next));
              },
            ),
          );
        }),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'This only adjusts your plan. It is not medical advice.',
          style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          text: 'Continue',
          onPressed: () {
            final nextStep = _draft.hasRedFlags ? 10 : 11;
            _updateDraft(_draft.copyWith(step: nextStep)).then((_) {
              if (nextStep == 11) _submitProfileAndGeneratePlan();
            });
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          text: 'None of these',
          onPressed: () {
            _updateDraft(_draft.copyWith(
              limitations: const [],
              healthFlags: const [],
              clearanceAck: false,
              step: 11,
            )).then((_) => _submitProfileAndGeneratePlan());
          },
        ),
      ],
    );
  }

  Widget _buildStep10RedFlagCaution() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TypewriterPrompt(
          text:
              'Caution advised. Please get a doctor\'s go-ahead before hard training. A gentle starter protocol is ready.',
        ),
        const SizedBox(height: AppSpacing.lg),
        CheckboxListTile(
          value: _draft.clearanceAck,
          activeColor: AppColors.primary,
          title: Text(
            'I have medical clearance for normal training (leave unchecked for the gentle starter plan)',
            style: AppTypography.bodyMedium,
          ),
          onChanged: (v) => _updateDraft(_draft.copyWith(clearanceAck: v ?? false)),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'Continue to Plan',
          onPressed: () {
            _updateDraft(_draft.copyWith(step: 11))
                .then((_) => _submitProfileAndGeneratePlan());
          },
        ),
      ],
    );
  }

  Widget _buildStep11PlanReveal() {
    if (_isBusy || _previewPlan == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HudPanel(
            useHeroGradient: true,
            showBrackets: true,
            bracketColor: AppColors.primary,
            child: Column(
              children: [
                Text(
                  'SYNTHESIZING TRAINING PROTOCOL',
                  style: AppTypography.hudTag.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const _TypewriterPrompt(text: 'Calculating your trials...'),
                const SizedBox(height: AppSpacing.xl),
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Calibrating weekly split, recovery cadence, and starting loads.',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SecondaryButton(
            text: 'Tap to retry',
            onPressed: _isBusy ? null : _submitProfileAndGeneratePlan,
          ),
        ],
      );
    }

    return OnboardingPlanReveal(
      plan: _previewPlan!,
      sessionMinutes: _draft.sessionMinutes,
      isBusy: _isBusy,
      onAcceptPlan: _acceptPlanAndContinue,
      onAdjustDays: () => _updateDraft(_draft.copyWith(step: 5)),
    );
  }

  Widget _buildStep12TrialIssued() {
    final quest = _firstQuest ?? ref.watch(hunterNotifierProvider).todayQuest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: TierCrestWidget(
            level: 1,
            size: 78,
            isCurrent: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'DAILY AWAKENING TRIAL ISSUED',
          textAlign: TextAlign.center,
          style: AppTypography.hudTag.copyWith(
            color: AppColors.primary,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          quest?.title ?? 'Level 1 Awakening Trial',
          textAlign: TextAlign.center,
          style: AppTypography.headingLarge,
        ),
        const SizedBox(height: AppSpacing.md),
        if (quest != null) ...[
          HudPanel(
            useHeroGradient: true,
            showBrackets: true,
            bracketColor: AppColors.rankViolet,
            borderColor: AppColors.rankViolet.withValues(alpha: 0.5),
            earnedGlowColor: AppColors.rankViolet,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RankBadge(rank: quest.rank, isEarned: true),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warningMuted,
                        borderRadius: AppSpacing.roundedFull,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '+${quest.rewardXp} EXP',
                        style: AppTypography.badge.copyWith(
                          color: AppColors.gold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(color: AppColors.border),
                const SizedBox(height: AppSpacing.xs),
                ...quest.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            item.description,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryMuted,
                            borderRadius: AppSpacing.roundedFull,
                          ),
                          child: Text(
                            '${item.targetCount} ${item.unit}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          HudPanel(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Your first daily trial is ready on your Hunter Dashboard.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium
                  .copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          text: 'BEGIN QUEST & LOG SESSION',
          onPressed: () async {
            final nav = Navigator.of(context);
            final activeSplit = ref.read(workoutsNotifierProvider).activeSplit;
            final matchedDay =
                activeSplit?.findDayForQuest(splitDayId: quest?.splitDayId);
            await ref.read(authNotifierProvider.notifier).checkAuthStatus();
            if (!mounted) return;
            nav.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainNavShell()),
              (_) => false,
            );
            if (quest != null && quest.isPending) {
              ref.read(hunterNotifierProvider.notifier).startQuest();
            }
            if (activeSplit != null &&
                matchedDay != null &&
                !matchedDay.isRest &&
                matchedDay.exercises.isNotEmpty) {
              nav.push(
                MaterialPageRoute(
                  builder: (_) => LogSessionScreen(
                    split: activeSplit,
                    day: matchedDay,
                  ),
                ),
              );
            } else {
              nav.push(
                MaterialPageRoute(builder: (_) => const HunterQuestScreen()),
              );
            }
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        SecondaryButton(
          text: 'Go to Home',
          onPressed: () async {
            await ref.read(authNotifierProvider.notifier).checkAuthStatus();
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainNavShell()),
              (_) => false,
            );
          },
        ),
      ],
    );
  }
}

class _SystemWindowFrame extends StatelessWidget {
  final Widget child;
  const _SystemWindowFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return HudPanel(
      padding: EdgeInsets.zero,
      showBrackets: true,
      bracketColor: AppColors.primary,
      borderColor: AppColors.borderStrong,
      child: child,
    );
  }
}

class _TypewriterPrompt extends StatefulWidget {
  final String text;
  const _TypewriterPrompt({required this.text});

  @override
  State<_TypewriterPrompt> createState() => _TypewriterPromptState();
}

class _TypewriterPromptState extends State<_TypewriterPrompt> {
  int _shown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant _TypewriterPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _timer?.cancel();
      _shown = 0;
      _start();
    }
  }

  void _start() {
    _timer = Timer.periodic(const Duration(milliseconds: 18), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_shown >= widget.text.length) {
        t.cancel();
        return;
      }
      setState(() => _shown++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppMotion.reduceMotion(context);
    final displayText = reduce || _shown >= widget.text.length
        ? widget.text
        : widget.text.substring(0, _shown);

    return GestureDetector(
      onTap: () {
        _timer?.cancel();
        setState(() => _shown = widget.text.length);
      },
      child: Text(
        displayText,
        style: AppTypography.headingMedium.copyWith(
          color: AppColors.textPrimary,
          height: 1.4,
        ),
      ),
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppSpacing.roundedMd,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: AppMotion.reduceMotion(context)
                ? Duration.zero
                : AppMotion.fast,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.primaryMuted : AppColors.surface2,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMedium.copyWith(
                      color:
                          selected ? AppColors.primary : AppColors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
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

class _SystemCheckTile extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;

  const _SystemCheckTile({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: AppSpacing.roundedMd,
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.reduceMotion(context)
                ? Duration.zero
                : AppMotion.fast,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? accentColor.withValues(alpha: 0.12)
                  : AppColors.surface2,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(
                color: selected ? accentColor : AppColors.border,
                width: selected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: AppMotion.reduceMotion(context)
                      ? Duration.zero
                      : AppMotion.fast,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: selected ? accentColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected ? accentColor : AppColors.borderStrong,
                      width: 1.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.bgMain,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.bodyMedium.copyWith(
                      color:
                          selected ? AppColors.textPrimary : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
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
