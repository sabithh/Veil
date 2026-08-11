// Veil Register Screen
// Shows animated key generation progress on submit.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../core/constants/app_constants.dart';
import '../widgets/google_logo.dart';

class RegisterScreen extends StatefulWidget {
  final VoidCallback onLoginTap;
  const RegisterScreen({super.key, required this.onLoginTap});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey       = GlobalKey<FormState>();
  final _userCtrl      = TextEditingController();
  final _emailCtrl     = TextEditingController();
  final _passCtrl      = TextEditingController();
  final _confirmCtrl   = TextEditingController();
  bool _obscurePass    = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(AuthRegisterRequested(
      username: _userCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: VeilColors.danger,
                duration: AppConstants.snackBarDuration,
              ),
            );
          }
        },
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final isGenerating = state is AuthKeyGenerating;

            return SafeArea(
              child: AnimatedSwitcher(
                duration: AppConstants.animationMedium,
                child: isGenerating
                    ? _KeyGenProgress(step: (state).step)
                    : _RegisterForm(
                        formKey:        _formKey,
                        userCtrl:       _userCtrl,
                        emailCtrl:      _emailCtrl,
                        passCtrl:       _passCtrl,
                        confirmCtrl:    _confirmCtrl,
                        obscurePass:    _obscurePass,
                        obscureConfirm: _obscureConfirm,
                        onTogglePass:   () => setState(() => _obscurePass = !_obscurePass),
                        onToggleConfirm: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        onSubmit:       _submit,
                        onLoginTap:     widget.onLoginTap,
                        onGoogleSignIn: () => context.read<AuthBloc>().add(
                            const AuthGoogleSignInRequested()),
                        isLoading:      state is AuthLoading,
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─── Register Form ────────────────────────────────────────────────────────────

class _RegisterForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController userCtrl, emailCtrl, passCtrl, confirmCtrl;
  final bool obscurePass, obscureConfirm, isLoading;
  final VoidCallback onTogglePass, onToggleConfirm, onSubmit, onLoginTap, onGoogleSignIn;

  const _RegisterForm({
    required this.formKey,
    required this.userCtrl,
    required this.emailCtrl,
    required this.passCtrl,
    required this.confirmCtrl,
    required this.obscurePass,
    required this.obscureConfirm,
    required this.onTogglePass,
    required this.onToggleConfirm,
    required this.onSubmit,
    required this.onLoginTap,
    required this.onGoogleSignIn,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 48),
            Text('veil', style: VeilTypography.wordmark)
            .animate().fadeIn(duration: 400.ms),

            const SizedBox(height: 48),

            Text('Create your identity.', style: VeilTypography.displayMedium)
            .animate(delay: 100.ms).fadeIn().slideY(begin: 0.1),

            const SizedBox(height: 8),
            Text('Your keys are generated on your device — never shared.',
                style: VeilTypography.bodyMedium)
            .animate(delay: 150.ms).fadeIn(),

            const SizedBox(height: 40),

            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: VeilColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: VeilColors.surfaceBorder),
              ),
              child: Column(
                children: [
                  TextFormField(
                    controller: userCtrl,
                    style: VeilTypography.bodyLarge,
                    decoration: const InputDecoration(
                      hintText: 'Username',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    validator: (v) {
                      if (v == null || v.trim().length < 3) return 'At least 3 characters';
                      if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(v.trim())) {
                        return 'Letters and numbers only';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: emailCtrl,
                    style: VeilTypography.bodyLarge,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    validator: (v) {
                      final value = v?.trim() ?? '';
                      if (value.isEmpty) return 'Email is required';
                      final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                      if (!emailRegex.hasMatch(value)) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: passCtrl,
                    style: VeilTypography.bodyLarge,
                    obscureText: obscurePass,
                    decoration: InputDecoration(
                      hintText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(obscurePass
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: onTogglePass,
                      ),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.length < 8) return 'At least 8 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: confirmCtrl,
                    style: VeilTypography.bodyLarge,
                    obscureText: obscureConfirm,
                    decoration: InputDecoration(
                      hintText: 'Confirm password',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirm
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: onToggleConfirm,
                      ),
                    ),
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => onSubmit(),
                    validator: (v) {
                      if (v != passCtrl.text) return 'Passwords do not match';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: isLoading ? null : onSubmit,
                    child: isLoading
                        ? const SizedBox(
                            height: 20, width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2,
                            ),
                          )
                        : Text('Create account', style: VeilTypography.labelLarge),
                  ),

                  const SizedBox(height: 12),

                  Row(children: [
                    const Expanded(child: Divider(color: VeilColors.surfaceBorder)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('or', style: VeilTypography.bodySmall
                          .copyWith(color: VeilColors.textMuted)),
                    ),
                    const Expanded(child: Divider(color: VeilColors.surfaceBorder)),
                  ]),

                  const SizedBox(height: 12),

                  OutlinedButton(
                    onPressed: isLoading ? null : onGoogleSignIn,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: VeilColors.surfaceBorder),
                      foregroundColor: VeilColors.textPrimary,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const GoogleLogo(),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Continue with Google',
                            style: VeilTypography.labelLarge,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate(delay: 200.ms).fadeIn().slideY(begin: 0.05),

            const SizedBox(height: 28),

            Center(
              child: TextButton(
                onPressed: onLoginTap,
                child: RichText(
                  text: TextSpan(
                    text: 'Already have an account? ',
                    style: VeilTypography.bodyMedium,
                    children: [
                      TextSpan(
                        text: 'Sign in',
                        style: VeilTypography.bodyMedium.copyWith(
                          color: VeilColors.purple,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ).animate(delay: 400.ms).fadeIn(),
          ],
        ),
      ),
    );
  }
}

// ─── Key Generation Progress ──────────────────────────────────────────────────

class _KeyGenProgress extends StatelessWidget {
  final String step;
  const _KeyGenProgress({required this.step});

  @override
  Widget build(BuildContext context) {
    final steps = [
      (key: 'Generating encryption keys',  done: true),
      (key: 'Uploading public key', done: step == 'uploading' || step == 'done'),
      (key: 'Securing identity',   done: step == 'done'),
    ];

    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Setting up Veil', style: VeilTypography.headlineLarge)
          .animate().fadeIn(),
          const SizedBox(height: 8),
          Text('Your encryption keys are being generated locally.',
              style: VeilTypography.bodyMedium)
          .animate(delay: 100.ms).fadeIn(),

          const SizedBox(height: 48),

          ...steps.asMap().entries.map((e) {
            final i    = e.key;
            final s    = e.value;
            final active = !s.done && (i == 0 || steps[i - 1].done);

            return Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: s.done
                          ? VeilColors.signalGreen
                          : active
                              ? VeilColors.purple.withValues(alpha: 0.3)
                              : VeilColors.surfaceBorder,
                      border: Border.all(
                        color: s.done
                            ? VeilColors.signalGreen
                            : active ? VeilColors.purple : VeilColors.surfaceBorder,
                        width: 2,
                      ),
                    ),
                    child: s.done
                        ? const Icon(Icons.check, color: Colors.black, size: 16)
                        : active
                            ? const SizedBox(
                                width: 14, height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(VeilColors.purple),
                                ),
                              )
                            : null,
                  ),
                  const SizedBox(width: 16),
                  Text(
                    s.key,
                    style: VeilTypography.bodyLarge.copyWith(
                      color: s.done
                          ? VeilColors.signalGreen
                          : active
                              ? VeilColors.textPrimary
                              : VeilColors.textMuted,
                    ),
                  ),
                ],
              ).animate(delay: Duration(milliseconds: i * 200)).fadeIn().slideX(begin: -0.1),
            );
          }),

          const SizedBox(height: 48),
          Row(
            children: [
              const Icon(Icons.shield_outlined, color: VeilColors.purple, size: 16),
              const SizedBox(width: 8),
              Text('Your keys never leave this device',
                  style: VeilTypography.labelMedium.copyWith(color: VeilColors.purple)),
            ],
          ).animate(delay: 600.ms).fadeIn(),
        ],
      ),
    );
  }
}
