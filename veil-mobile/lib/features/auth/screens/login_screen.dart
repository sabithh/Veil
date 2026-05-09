// Veil Login Screen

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

class LoginScreen extends StatefulWidget {
  final VoidCallback onRegisterTap;
  const LoginScreen({super.key, required this.onRegisterTap});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _userCtrl    = TextEditingController();
  final _passCtrl    = TextEditingController();
  bool _obscurePass  = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _showForgotPassword(BuildContext context) {
    final emailCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        title: Text('Reset password', style: VeilTypography.titleLarge),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: emailCtrl,
            style: VeilTypography.bodyLarge,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            decoration: const InputDecoration(
              hintText: 'Your email address',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) {
              final val = v?.trim() ?? '';
              if (val.isEmpty) return 'Enter your email';
              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(val)) {
                return 'Enter a valid email';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final loading = state is AuthLoading;
              return TextButton(
                onPressed: loading
                    ? null
                    : () {
                        if (formKey.currentState!.validate()) {
                          context.read<AuthBloc>().add(
                            AuthForgotPasswordRequested(
                              email: emailCtrl.text.trim(),
                            ),
                          );
                        }
                      },
                child: loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: VeilColors.purple,
                        ),
                      )
                    : Text('Send link',
                        style: TextStyle(color: VeilColors.purple)),
              );
            },
          ),
        ],
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(AuthLoginRequested(
      identifier: _userCtrl.text.trim(),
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
          if (state is AuthPasswordResetSent) {
            Navigator.of(context).pop(); // close dialog if open
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Reset link sent to ${state.email}'),
                backgroundColor: VeilColors.signalGreenDim,
                duration: AppConstants.snackBarDuration,
              ),
            );
          }
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 48),

                  // ─── Wordmark ─────────────────────────────────────────────
                  Text('veil', style: VeilTypography.wordmark)
                  .animate().fadeIn(duration: 500.ms).slideY(begin: -0.1),

                  const SizedBox(height: 48),

                  // ─── Heading ──────────────────────────────────────────────
                  Text('Welcome back.', style: VeilTypography.displayMedium)
                  .animate(delay: 100.ms).fadeIn().slideY(begin: 0.1),

                  const SizedBox(height: 8),
                  Text('Sign in to your encrypted identity.',
                      style: VeilTypography.bodyMedium)
                  .animate(delay: 150.ms).fadeIn(),

                  const SizedBox(height: 40),

                  // ─── Card ─────────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: VeilColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: VeilColors.surfaceBorder),
                    ),
                    child: Column(
                      children: [
                        // Username
                        TextFormField(
                          controller: _userCtrl,
                          style: VeilTypography.bodyLarge,
                          decoration: const InputDecoration(
                            hintText: 'Username or email',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Enter username or email';
                            }

                            final value = v.trim();
                            if (value.contains('@')) {
                              final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                              if (!emailRegex.hasMatch(value)) return 'Enter a valid email';
                              return null;
                            }

                            if (value.length < 3) return 'Username too short';
                            if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(value)) {
                              return 'Letters and numbers only';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Password
                        TextFormField(
                          controller: _passCtrl,
                          style: VeilTypography.bodyLarge,
                          obscureText: _obscurePass,
                          decoration: InputDecoration(
                            hintText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePass
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined),
                              onPressed: () => setState(() => _obscurePass = !_obscurePass),
                            ),
                          ),
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Enter your password';
                            return null;
                          },
                        ),

                        const SizedBox(height: 8),

                        // Forgot password
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => _showForgotPassword(context),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 32),
                            ),
                            child: Text(
                              'Forgot password?',
                              style: VeilTypography.bodySmall.copyWith(
                                color: VeilColors.purple,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Submit
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            final isLoading = state is AuthLoading;
                            return ElevatedButton(
                              onPressed: isLoading ? null : _submit,
                              child: isLoading
                                  ? const SizedBox(
                                      height: 20, width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text('Sign in', style: VeilTypography.labelLarge),
                            );
                          },
                        ),

                        const SizedBox(height: 12),

                        // Divider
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

                        // Google sign-in
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            final isLoading = state is AuthLoading;
                            return OutlinedButton(
                              onPressed: isLoading
                                  ? null
                                  : () => context.read<AuthBloc>().add(
                                      const AuthGoogleSignInRequested()),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: VeilColors.surfaceBorder),
                                foregroundColor: VeilColors.textPrimary,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const GoogleLogo(),
                                  const SizedBox(width: 10),
                                  Text('Continue with Google',
                                      style: VeilTypography.labelLarge),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ).animate(delay: 200.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05),

                  const SizedBox(height: 28),

                  // ─── Register Link ────────────────────────────────────────
                  Center(
                    child: TextButton(
                      onPressed: widget.onRegisterTap,
                      child: RichText(
                        text: TextSpan(
                          text: 'New to Veil? ',
                          style: VeilTypography.bodyMedium,
                          children: [
                            TextSpan(
                              text: 'Create account',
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

                  const SizedBox(height: 40),

                  // ─── Developer Tag ────────────────────────────────────────
                  Center(
                    child: Text(
                      'Developed by Barghah',
                      style: VeilTypography.labelSmall.copyWith(
                        color: VeilColors.purple.withValues(alpha: 0.5),
                        letterSpacing: 0.4,
                      ),
                    ),
                  ).animate(delay: 600.ms).fadeIn(),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
