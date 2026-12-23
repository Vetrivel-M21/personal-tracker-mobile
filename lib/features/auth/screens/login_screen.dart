import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../providers/auth_provider.dart';
import 'forgot_password_screen.dart';
import 'verify_email_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _selectedTab = 0;

  // Tab 0: Username & Password Sign In
  final _loginFormKey = GlobalKey<FormState>();
  final _loginUsernameController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  bool _obscureLoginPassword = true;

  // Tab 1: Create Account (Username + Email + Password + DOB, no OTP)
  final _signupFormKey = GlobalKey<FormState>();
  final _regUsernameController = TextEditingController();
  final _regDisplayNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regDobController = TextEditingController();
  final _regReferralController = TextEditingController();
  bool _obscureRegPassword = true;
  DateTime? _selectedDob;

  String? _localError;
  String? _localInfo;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      if (!mounted) return;
      setState(() {
        _selectedTab = _tabController.index;
        _localError = null;
        _localInfo = null;
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginUsernameController.dispose();
    _loginPasswordController.dispose();
    _regUsernameController.dispose();
    _regDisplayNameController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regDobController.dispose();
    _regReferralController.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    _tabController.animateTo(index);
    setState(() {
      _selectedTab = index;
      _localError = null;
      _localInfo = null;
    });
  }

  Future<void> _handleLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _localError = null;
      _localInfo = null;
    });

    final username = _loginUsernameController.text.trim();
    final success = await ref.read(authNotifierProvider.notifier).login(
          username,
          _loginPasswordController.text,
        );

    if (!success && mounted) {
      final notifier = ref.read(authNotifierProvider.notifier);
      if (notifier.lastErrorCode == 'EMAIL_NOT_VERIFIED') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VerifyEmailScreen(username: username),
          ),
        );
        return;
      }

      setState(() {
        _localError =
            ref.read(authNotifierProvider).errorMessage ?? 'Login failed';
      });
    }
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _selectedDob ?? DateTime(now.year - 20, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1920, 1, 1),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              onPrimary: AppColors.onPrimary,
              surface: AppColors.surface2,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDob = picked;
        final mm = picked.month.toString().padLeft(2, '0');
        final dd = picked.day.toString().padLeft(2, '0');
        _regDobController.text = '${picked.year}-$mm-$dd';
      });
    }
  }

  Future<void> _handleCreateAccount() async {
    if (!_signupFormKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _localError = null;
      _localInfo = null;
    });

    final username = _regUsernameController.text.trim();
    final rawDisplayName = _regDisplayNameController.text.trim();
    final displayName = rawDisplayName.isNotEmpty ? rawDisplayName : username;
    final email = _regEmailController.text.trim();
    final password = _regPasswordController.text;
    final dob = _regDobController.text.trim();
    final referral = _regReferralController.text.trim();

    final res = await ref.read(authNotifierProvider.notifier).signup(
          username: username,
          password: password,
          displayName: displayName,
          email: email,
          dateOfBirth: dob,
          referralCode: referral.isNotEmpty ? referral : null,
        );

    if (!mounted) return;
    if (res == null) {
      setState(() {
        _localError = ref.read(authNotifierProvider).errorMessage ??
            'Could not create account. Please try again.';
      });
      return;
    }

    final pending = res['pending_verification'] == true;
    final emailHint = res['email_hint'] as String?;
    if (pending) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(
            username: username,
            emailHint: emailHint ?? email,
          ),
        ),
      );
      return;
    }

    final loggedIn = await ref
        .read(authNotifierProvider.notifier)
        .login(username, password);
    if (!loggedIn && mounted) {
      _loginUsernameController.text = username;
      _switchTab(0);
      setState(() {
        _localInfo = 'Account created! Sign in with your username and password.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.status == AuthStatus.loading;
    final errorToShow = _localError ??
        (authState.status == AuthStatus.error ? authState.errorMessage : null);

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand Emblem & Header
                Center(
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.primaryMuted,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.primaryGlow,
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.fitness_center,
                      size: 32,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'E-RANKER',
                  style: AppTypography.displayMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'PERSONAL LEVELING PROTOCOL',
                  style: AppTypography.hudTag.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 2.0,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),

                // Main Auth Card (2-tab: Sign In | Create Account)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface1,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 44,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicator: BoxDecoration(
                            color: AppColors.surface3,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.45),
                            ),
                          ),
                          indicatorSize: TabBarIndicatorSize.tab,
                          labelColor: AppColors.textPrimary,
                          unselectedLabelColor: AppColors.textSecondary,
                          labelStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          unselectedLabelStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                          dividerColor: Colors.transparent,
                          tabs: const [
                            Tab(text: 'Sign In'),
                            Tab(text: 'Create Account'),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      if (errorToShow != null) ...[
                        _StatusBanner(
                          message: errorToShow,
                          isError: true,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (_localInfo != null) ...[
                        _StatusBanner(
                          message: _localInfo!,
                          isError: false,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      if (_selectedTab == 0) _buildSignInTab(isLoading),
                      if (_selectedTab == 1) _buildCreateAccountTab(isLoading),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _selectedTab == 1
                          ? 'Already have an account?'
                          : "Don't have an account?",
                      style: AppTypography.bodySmall,
                    ),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () => _switchTab(_selectedTab == 1 ? 0 : 1),
                      child: Text(
                        _selectedTab == 1 ? 'Sign In' : 'Create Account',
                        style: AppTypography.button.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSignInTab(bool isLoading) {
    return Form(
      key: _loginFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _loginUsernameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Username',
              hintText: 'Enter your username',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _loginPasswordController,
            obscureText: _obscureLoginPassword,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'Enter your password',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureLoginPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(
                    () => _obscureLoginPassword = !_obscureLoginPassword),
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'Enter your password' : null,
            onFieldSubmitted: (_) => _handleLogin(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: isLoading
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(
                            initialUsername:
                                _loginUsernameController.text.trim(),
                          ),
                        ),
                      );
                    },
              child: Text(
                'Forgot Password?',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          PrimaryButton(
            text: 'SIGN IN',
            icon: Icons.arrow_forward_rounded,
            isLoading: isLoading,
            onPressed: _handleLogin,
          ),
        ],
      ),
    );
  }

  Widget _buildCreateAccountTab(bool isLoading) {
    return Form(
      key: _signupFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _regUsernameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Username',
              hintText: 'e.g. hunter_alex',
              prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
            ),
            validator: (v) {
              final trimmed = v?.trim() ?? '';
              if (trimmed.length < 3) {
                return 'Username must be at least 3 characters';
              }
              if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(trimmed)) {
                return 'Use only letters, numbers, and underscores';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _regEmailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              hintText: 'you@example.com',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (v) {
              final trimmed = v?.trim() ?? '';
              if (trimmed.isEmpty ||
                  !trimmed.contains('@') ||
                  !trimmed.contains('.')) {
                return 'Enter a valid email address';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _regPasswordController,
            obscureText: _obscureRegPassword,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Password',
              hintText: 'At least 6 characters',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureRegPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () =>
                    setState(() => _obscureRegPassword = !_obscureRegPassword),
              ),
            ),
            validator: (v) {
              if (v == null || v.length < 6) {
                return 'Password must be at least 6 characters';
              }
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _regDisplayNameController,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Display Name (Optional)',
              hintText: 'Defaults to your username',
              prefixIcon: Icon(Icons.badge_outlined, size: 20),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _regDobController,
            readOnly: true,
            onTap: _pickDateOfBirth,
            decoration: const InputDecoration(
              labelText: 'Date of Birth',
              hintText: 'YYYY-MM-DD',
              prefixIcon: Icon(Icons.cake_outlined, size: 20),
              suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Select your date of birth'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _regReferralController,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Referral Code (Optional)',
              hintText: 'Enter invite code if you have one',
              prefixIcon: Icon(Icons.card_giftcard_outlined, size: 20),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            text: 'CREATE ACCOUNT',
            icon: Icons.person_add_alt_1_rounded,
            isLoading: isLoading,
            onPressed: _handleCreateAccount,
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _StatusBanner({
    required this.message,
    required this.isError,
  });

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.danger : AppColors.success;
    final bg = isError ? AppColors.dangerMuted : AppColors.successMuted;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.check_circle_outline_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySmall.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
