// Veil Forgot Password Screen — Email entry step before OTP is sent

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback onBackToLogin;

  const ForgotPasswordScreen({
    super.key,
    required this.onBackToLogin,
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          AuthForgotPasswordRequested(email: _emailCtrl.text.trim()),
        );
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
                  Expanded(child: Text(state.message)),
                ]),
                backgroundColor: VeilColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          // AuthOtpPending is handled by the router — OTP screen will be shown.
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

                  // ─── Wordmark ────────────────────────────────────────────
                  Text('veil', style: VeilTypography.wordmark)
                      .animate()
                      .fadeIn(duration: 500.ms),

                  const SizedBox(height: 48),

                  // ─── Icon ────────────────────────────────────────────────
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: VeilColors.purpleFaint,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: VeilColors.purple.withValues(alpha: 0.3)),
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: VeilColors.purple,
                      size: 32,
                    ),
                  ).animate(delay: 100.ms).fadeIn().scale(begin: const Offset(0.8, 0.8)),

                  const SizedBox(height: 28),

                  // ─── Heading ─────────────────────────────────────────────
                  Text('Forgot your password?', style: VeilTypography.displayMedium)
                      .animate(delay: 150.ms)
                      .fadeIn()
                      .slideY(begin: 0.1),

                  const SizedBox(height: 12),

                  Text(
                    'Enter your email address and we\'ll send you a 6-digit verification code.',
                    style: VeilTypography.bodyMedium,
                  ).animate(delay: 200.ms).fadeIn(),

                  const SizedBox(height: 40),

                  // ─── Card ────────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: VeilColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: VeilColors.surfaceBorder),
                    ),
                    child: Column(
                      children: [
                        // Email field
                        TextFormField(
                          controller: _emailCtrl,
                          style: VeilTypography.bodyLarge,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            hintText: 'Email address',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Enter your email address';
                            }
                            final emailRegex =
                                RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                            if (!emailRegex.hasMatch(v.trim())) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 24),

                        // Submit button
                        BlocBuilder<AuthBloc, AuthState>(
                          builder: (context, state) {
                            final isLoading = state is AuthLoading;
                            return SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isLoading ? null : _submit,
                                child: isLoading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text('Send code',
                                        style: VeilTypography.labelLarge),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ).animate(delay: 250.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05),

                  const SizedBox(height: 28),

                  // ─── Back to login ────────────────────────────────────────
                  Center(
                    child: TextButton(
                      onPressed: widget.onBackToLogin,
                      child: RichText(
                        text: TextSpan(
                          text: 'Remember it? ',
                          style: VeilTypography.bodyMedium,
                          children: [
                            TextSpan(
                              text: 'Back to sign in',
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
          ),
        ),
      ),
    );
  }
}
