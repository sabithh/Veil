// Veil Email Confirmation Pending Screen

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class EmailConfirmationScreen extends StatelessWidget {
  final String email;
  final VoidCallback onBackToLogin;

  const EmailConfirmationScreen({
    super.key,
    required this.email,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 48),

              Text('veil', style: VeilTypography.wordmark)
                  .animate().fadeIn(duration: 500.ms),

              const SizedBox(height: 48),

              // Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: VeilColors.purpleFaint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VeilColors.purple.withValues(alpha: 0.3)),
                ),
                child: const Icon(
                  Icons.mark_email_unread_outlined,
                  color: VeilColors.purple,
                  size: 32,
                ),
              ).animate(delay: 100.ms).fadeIn().scale(begin: const Offset(0.8, 0.8)),

              const SizedBox(height: 28),

              Text('Confirm your email', style: VeilTypography.displayMedium)
                  .animate(delay: 150.ms).fadeIn().slideY(begin: 0.1),

              const SizedBox(height: 12),

              RichText(
                text: TextSpan(
                  style: VeilTypography.bodyMedium,
                  children: [
                    const TextSpan(text: 'We sent a confirmation link to '),
                    TextSpan(
                      text: email,
                      style: VeilTypography.bodyMedium.copyWith(
                        color: VeilColors.purple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const TextSpan(
                      text: '.\n\nTap the link in that email to activate your account, then sign in.',
                    ),
                  ],
                ),
              ).animate(delay: 200.ms).fadeIn(),

              const SizedBox(height: 40),

              // Info box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: VeilColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: VeilColors.surfaceBorder),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: VeilColors.textMuted, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Check your spam folder if you don't see it within a few minutes.",
                        style: VeilTypography.bodySmall
                            .copyWith(color: VeilColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ).animate(delay: 300.ms).fadeIn(),

              const Spacer(),

              // Back to sign in
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onBackToLogin,
                  child: Text('Back to sign in', style: VeilTypography.labelLarge),
                ),
              ).animate(delay: 400.ms).fadeIn(),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
