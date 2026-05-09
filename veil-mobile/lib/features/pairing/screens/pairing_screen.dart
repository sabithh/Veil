// Veil Pairing Screen
// Shows step-by-step pairing progress with animated indicators.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

enum PairingStep {
  generatingKeys,
  performingExchange,
  negotiatingFrequencies,
  savingToDevice,
  established,
}

class PairingScreen extends StatelessWidget {
  final String friendUsername;
  final PairingStep currentStep;
  final String? errorMessage;

  const PairingScreen({
    super.key,
    required this.friendUsername,
    required this.currentStep,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        title: Text('Pairing with $friendUsername', style: VeilTypography.titleLarge),
        automaticallyImplyLeading: currentStep != PairingStep.established,
        leading: currentStep == PairingStep.established
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            // ─── Header ───────────────────────────────────────────────────
            Text('Establishing Veil', style: VeilTypography.headlineLarge)
            .animate().fadeIn(),
            const SizedBox(height: 8),
            Text(
              'Setting up end-to-end encrypted radio channel...',
              style: VeilTypography.bodyMedium,
            ).animate(delay: 100.ms).fadeIn(),

            const SizedBox(height: 48),

            // ─── Steps ────────────────────────────────────────────────────
            ..._buildSteps(),

            const Spacer(),

            // ─── Error ────────────────────────────────────────────────────
            if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: VeilColors.dangerFaint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: VeilColors.danger.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: VeilColors.danger),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(errorMessage!,
                          style: VeilTypography.bodyMedium.copyWith(color: VeilColors.danger)),
                    ),
                  ],
                ),
              ).animate().fadeIn(),

            const SizedBox(height: 24),

            // ─── Security note ────────────────────────────────────────────
            Row(
              children: [
                const Icon(Icons.shield_outlined, color: VeilColors.purple, size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your keys never leave this device — the server only sees public keys.',
                    style: VeilTypography.labelSmall.copyWith(color: VeilColors.purple),
                  ),
                ),
              ],
            ).animate(delay: 600.ms).fadeIn(),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSteps() {
    final steps = [
      (label: 'Generating encryption keys',   step: PairingStep.generatingKeys),
      (label: 'Performing key exchange',      step: PairingStep.performingExchange),
      (label: 'Negotiating frequencies',      step: PairingStep.negotiatingFrequencies),
      (label: 'Saving to device',             step: PairingStep.savingToDevice),
      (label: 'Veil established',             step: PairingStep.established),
    ];

    return steps.asMap().entries.map((e) {
      final i = e.key;
      final s = e.value;
      final done    = currentStep.index > s.step.index;
      final active  = currentStep == s.step;
      final pending = currentStep.index < s.step.index;

      return Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(
          children: [
            // Step indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              width: 32, height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? VeilColors.signalGreen
                    : active
                        ? VeilColors.purple.withValues(alpha: 0.2)
                        : VeilColors.surfaceElevated,
                border: Border.all(
                  color: done
                      ? VeilColors.signalGreen
                      : active ? VeilColors.purple : VeilColors.surfaceBorder,
                  width: 1.5,
                ),
                boxShadow: done
                    ? [BoxShadow(color: VeilColors.signalGreen.withValues(alpha: 0.3),
                          blurRadius: 8, spreadRadius: 1)]
                    : active
                        ? [BoxShadow(color: VeilColors.purple.withValues(alpha: 0.3),
                              blurRadius: 8, spreadRadius: 1)]
                        : null,
              ),
              child: Center(
                child: done
                    ? const Icon(Icons.check_rounded, color: Colors.black, size: 16)
                    : active
                        ? const SizedBox(
                            width: 14, height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(VeilColors.purple),
                            ),
                          )
                        : Text(
                            '${i + 1}',
                            style: VeilTypography.labelSmall.copyWith(
                              color: pending ? VeilColors.textMuted : VeilColors.textPrimary,
                            ),
                          ),
              ),
            ),

            const SizedBox(width: 16),

            // Connection line + label
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.label,
                    style: VeilTypography.bodyLarge.copyWith(
                      color: done
                          ? VeilColors.signalGreen
                          : active ? VeilColors.textPrimary : VeilColors.textMuted,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  if (active && !done)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('In progress...', style: VeilTypography.bodySmall
                          .copyWith(color: VeilColors.purple)),
                    ),
                  if (done)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Complete', style: VeilTypography.bodySmall
                          .copyWith(color: VeilColors.signalGreen)),
                    ),
                ],
              ),
            ),
          ],
        ).animate(delay: Duration(milliseconds: i * 150)).fadeIn().slideX(begin: -0.08),
      );
    }).toList();
  }
}
