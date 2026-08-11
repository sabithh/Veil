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
  final _formKey      = GlobalKey<FormState>();
  final _userCtrl     = TextEditingController();
  final _passCtrl     = TextEditingController();
  final _userFocusNode = FocusNode();
  bool _obscurePass   = true;

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _userFocusNode.dispose();
    super.dispose();
  }

  String _friendlyAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid credentials') ||
        lower.contains('wrong password')) {
      return 'Wrong username or password. Please try again.';
    }
    if (lower.contains('email not confirmed') ||
        lower.contains('not confirmed')) {
      return 'Your email isn\'t verified yet. Check your inbox for a confirmation link.';
    }
    if (lower.contains('user not found') ||
        lower.contains('no user found') ||
        lower.contains('account not found')) {
      return 'No account found with that username or email.';
    }
    if (lower.contains('rate limit') ||
        lower.contains('too many requests') ||
        lower.contains('too many attempts')) {
      return 'Too many attempts. Please wait a moment before trying again.';
    }
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('connection refused') ||
        lower.contains('failed host lookup')) {
      return 'Connection failed. Check your internet and try again.';
    }
    if (lower.contains('weak password') ||
        lower.contains('password should be at least')) {
      return 'Password is too weak. Use at least 8 characters.';
    }
    if (lower.contains('email') && lower.contains('already')) {
      return 'An account with this email already exists. Try signing in instead.';
    }
    if (lower.contains('google') || lower.contains('oauth') || lower.contains('provider')) {
      return 'Google sign-in failed. Please try again or use email and password.';
    }
    return raw
        .replaceFirst('Exception: ', '')
        .replaceFirst('AuthException: ', '')
        .replaceFirst('PostgrestException: ', '');
  }

  void _showForgotPassword(BuildContext context) {
    final identifier = _userCtrl.text.trim();
    if (identifier.isEmpty) {
      // Focus the field and let the user know to fill it in first.
      _userCtrl.clear();
      FocusScope.of(context).requestFocus(_userFocusNode);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your email or username above first.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }
    context.read<AuthBloc>().add(
      AuthForgotPasswordRequested(email: identifier),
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
                content: Row(children: [
                  const Icon(Icons.error_outline_rounded,
                      color: Colors.white, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(_friendlyAuthError(state.message))),
                ]),
                backgroundColor: VeilColors.danger,
                behavior: SnackBarBehavior.floating,
                duration: AppConstants.snackBarDuration,
              ),
            );
          }
          // AuthOtpPending is handled by the router — just close the dialog.
          if (state is AuthOtpPending) {
            Navigator.of(context, rootNavigator: true).popUntil(
              (route) => route.isFirst,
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
                          focusNode: _userFocusNode,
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
