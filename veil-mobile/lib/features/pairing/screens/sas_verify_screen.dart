// Veil SAS Verification Screen
// After QR pairing computes a shared key, both peers must verify a 6-digit
// short authentication string out-of-band (visually compare on both screens).
// If the codes match, the ECDH wasn't tampered with — pairing is genuine.
// If they don't match, the QR was swapped or modified — abort.

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class SasVerifyScreen extends StatelessWidget {
  final String friendUsername;
  final String sas;
  final VoidCallback onConfirm;
  final VoidCallback onReject;

  const SasVerifyScreen({
    super.key,
    required this.friendUsername,
    required this.sas,
    required this.onConfirm,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        title: Text('Verify pairing', style: VeilTypography.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: onReject,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Text(
              'Confirm with $friendUsername',
              style: VeilTypography.headlineLarge,
            ).animate().fadeIn(),
            const SizedBox(height: 8),
            Text(
              'For offline pairing, BOTH phones must scan each other\'s QR codes. If the other phone doesn\'t show a code yet, have them scan your QR code too.\n\nOnce both phones show the code below, verify they match.',
              style: VeilTypography.bodyMedium,
            ).animate(delay: 100.ms).fadeIn(),
            const SizedBox(height: 32),

            // ─── The SAS itself ───────────────────────────────────────────
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
                decoration: BoxDecoration(
                  color: VeilColors.purpleFaint,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: VeilColors.purple, width: 1.5),
                ),
                child: Text(
                  sas,
                  style: VeilTypography.headlineLarge.copyWith(
                    fontFamily: 'monospace',
                    fontSize: 44,
                    fontWeight: FontWeight.w700,
                    color: VeilColors.purple,
                    letterSpacing: 4,
                  ),
                ),
              ).animate(delay: 200.ms).scale(begin: const Offset(0.8, 0.8)),
            ),

            const SizedBox(height: 32),

            Row(
              children: [
                const Icon(Icons.shield_outlined, color: VeilColors.purple, size: 14),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'This 6-digit code is derived from the shared encryption key. A MitM attack would produce different codes on each device.',
                    style: VeilTypography.labelSmall.copyWith(color: VeilColors.purple),
                  ),
                ),
              ],
            ).animate(delay: 400.ms).fadeIn(),

            const Spacer(),

            // ─── Actions ─────────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: VeilColors.danger),
                      foregroundColor: VeilColors.danger,
                    ),
                    child: const Text("Codes don't match"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: onConfirm,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Codes match'),
                  ),
                ),
              ],
            ).animate(delay: 500.ms).fadeIn().slideY(begin: 0.2),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
