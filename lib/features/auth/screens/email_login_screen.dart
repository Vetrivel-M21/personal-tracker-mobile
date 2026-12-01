import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../widgets/app_buttons.dart';
import '../providers/auth_provider.dart';

class EmailLoginScreen extends ConsumerStatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  ConsumerState<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends ConsumerState<EmailLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();

  bool _codeSent = false;
  bool _isSending = false;
  String? _emailHint;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isSending = true);
    final email = _emailController.text.trim();
    final hint = await ref.read(authNotifierProvider.notifier).requestEmailLoginOtp(email);
    if (!mounted) return;
    setState(() => _isSending = false);

    if (hint != null) {
      setState(() {
        _codeSent = true;
        _emailHint = hint;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('6-digit sign-in code sent to $hint'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      final err = ref.read(authNotifierProvider).errorMessage ?? 'Could not send code';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
    }
  }

  Future<void> _verifyCode() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final success = await ref.read(authNotifierProvider.notifier).verifyEmailLoginOtp(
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
    final isVerifying = ref.watch(authNotifierProvider).status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppColors.bgMain,
      appBar: AppBar(
        backgroundColor: AppColors.bgMain,
        title: Text('Sign in with Email', style: AppTypography.headingMedium),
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
                  _codeSent ? 'Enter your 6-digit code' : 'Passwordless Email Sign-In',
                  style: AppTypography.displayMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _codeSent
                      ? 'We sent a one-time verification code to ${_emailHint ?? _emailController.text.trim()}.'
                      : 'Enter your email address to receive a 6-digit one-time sign-in code.',
                  style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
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
                        textInputAction: _codeSent ? TextInputAction.next : TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'you@example.com',
                          prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                        ),
                        validator: (v) {
                          final trimmed = v?.trim() ?? '';
                          if (trimmed.isEmpty || !trimmed.contains('@') || !trimmed.contains('.')) {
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
                          maxLength: 6,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: '6-Digit Code',
                            hintText: '000000',
                            counterText: '',
                            prefixIcon: Icon(Icons.pin_outlined, size: 20),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().length != 6) ? 'Enter 6-digit code' : null,
                          onFieldSubmitted: (_) => _verifyCode(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  text: _codeSent ? 'Verify & Sign In' : 'Send 6-Digit Code',
                  icon: Icons.arrow_forward_rounded,
                  isLoading: _isSending || isVerifying,
                  onPressed: _codeSent ? _verifyCode : _sendCode,
                ),
                if (_codeSent) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: _isSending ? null : () => setState(() => _codeSent = false),
                        child: const Text('Change email'),
                      ),
                      TextButton(
                        onPressed: _isSending ? null : _sendCode,
                        child: const Text('Resend code'),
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
