// Veil New Password Screen — set a new password after recovery OTP is verified

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _passCtrl  = TextEditingController();
  final _confCtrl  = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConf = true;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          AuthPasswordUpdateRequested(newPassword: _passCtrl.text),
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
                content: Text(state.message),
                backgroundColor: VeilColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        child: SafeArea(
          child: SingleChildScrollView(
            padding:
                const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 48),

                  // ─── Wordmark ─────────────────────────────────────────────
                  Text('veil', style: VeilTypography.wordmark)
                      .animate()
                      .fadeIn(duration: 500.ms),

                  const SizedBox(height: 48),

                  // ─── Icon ─────────────────────────────────────────────────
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
                  )
                      .animate(delay: 100.ms)
                      .fadeIn()
                      .scale(begin: const Offset(0.8, 0.8)),

                  const SizedBox(height: 28),

                  // ─── Heading ──────────────────────────────────────────────
                  Text('Set new password.', style: VeilTypography.displayMedium)
                      .animate(delay: 150.ms)
                      .fadeIn()
                      .slideY(begin: 0.1),

                  const SizedBox(height: 8),

                  Text(
                    'Choose a strong password you haven\'t used before.',
                    style: VeilTypography.bodyMedium,
                  ).animate(delay: 200.ms).fadeIn(),

                  const SizedBox(height: 40),

                  // ─── Form card ────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: VeilColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: VeilColors.surfaceBorder),
                    ),
                    child: Column(
                      children: [
                        // New password
                        TextFormField(
                          controller: _passCtrl,
                          style: VeilTypography.bodyLarge,
                          obscureText: _obscurePass,
                          decoration: InputDecoration(
                            hintText: 'New password',
                            prefixIcon:
                                const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePass
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined),
                              onPressed: () => setState(
                                  () => _obscurePass = !_obscurePass),
                            ),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Enter a new password';
                            }
                            if (v.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 16),

                        // Confirm password
                        TextFormField(
                          controller: _confCtrl,
                          style: VeilTypography.bodyLarge,
                          obscureText: _obscureConf,
                          decoration: InputDecoration(
                            hintText: 'Confirm password',
                            prefixIcon:
                                const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConf
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined),
                              onPressed: () => setState(
                                  () => _obscureConf = !_obscureConf),
                            ),
                          ),
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'Please confirm your password';
                            }
                            if (v != _passCtrl.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),

                        const SizedBox(height: 24),

                        // ─── Submit button ────────────────────────────────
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
                                    : Text(
                                        'Update password',
                                        style: VeilTypography.labelLarge,
                                      ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ).animate(delay: 250.ms).fadeIn(duration: 400.ms).slideY(begin: 0.05),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
