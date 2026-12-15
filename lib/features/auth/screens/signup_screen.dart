import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../providers/auth_provider.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  bool _codeSent = false;
  bool _isSending = false;
  String? _emailHint;
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startCooldown([int seconds = 60]) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSending = true);
    final email = _emailController.text.trim();
    final hint =
        await ref.read(authNotifierProvider.notifier).requestEmailLoginOtp(email);
    if (!mounted) return;
    setState(() => _isSending = false);

    if (hint != null) {
      setState(() {
        _codeSent = true;
        _emailHint = hint;
      });
      _startCooldown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('6-digit verification code sent to $hint'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      final err =
          ref.read(authNotifierProvider).errorMessage ?? 'Could not send code';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _verifyAndRegister() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final success =
        await ref.read(authNotifierProvider.notifier).verifyEmailLoginOtp(
              email: _emailController.text.trim(),
              code: _codeController.text.trim(),
            );

    if (!mounted) return;
    if (success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      final err = ref.read(authNotifierProvider).errorMessage ?? 'Invalid code';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVerifying =
        ref.watch(authNotifierProvider).status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        backgroundColor: AppColors.bgMain,
        title: Text('Register with Email', style: AppTypography.headingMedium),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _codeSent ? 'Verify your email' : 'Create your Hunter account',
                  style: AppTypography.displayMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _codeSent
                      ? 'Enter the 6-digit OTP sent to ${_emailHint ?? _emailController.text.trim()} to complete registration.'
                      : 'Enter your email address. We will send a 6-digit OTP to verify and create your account.',
                  style: AppTypography.bodyMedium
                      .copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface1,
                    borderRadius: AppSpacing.roundedLg,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _emailController,
                        enabled: !_codeSent,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: _codeSent
                            ? TextInputAction.next
                            : TextInputAction.done,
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
                      if (_codeSent) ...[
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _codeController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          maxLength: 6,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: '6-Digit OTP Code',
                            hintText: '000000',
                            counterText: '',
                            prefixIcon: Icon(Icons.pin_outlined, size: 20),
                          ),
                          validator: (v) => (v == null || v.trim().length != 6)
                              ? 'Enter 6-digit OTP code'
                              : null,
                          onFieldSubmitted: (_) => _verifyAndRegister(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  text: _codeSent ? 'Verify & Create Account' : 'Send OTP Code',
                  icon: Icons.arrow_forward_rounded,
                  isLoading: _isSending || isVerifying,
                  onPressed: _codeSent ? _verifyAndRegister : _sendCode,
                ),
                if (_codeSent) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _isSending
                            ? null
                            : () {
                                _cooldownTimer?.cancel();
                                _codeController.clear();
                                setState(() {
                                  _codeSent = false;
                                  _cooldownSeconds = 0;
                                });
                              },
                        child: const Text('Change email'),
                      ),
                      TextButton(
                        onPressed: (_isSending || _cooldownSeconds > 0)
                            ? null
                            : _sendCode,
                        child: Text(
                          _cooldownSeconds > 0
                              ? 'Resend in ${_cooldownSeconds}s'
                              : 'Resend OTP',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
