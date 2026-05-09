// Veil Pairing Success Screen

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class PairingSuccessScreen extends StatelessWidget {
  final String friendUsername;
  final double primaryFrequency;
  final VoidCallback onOpenChat;

  const PairingSuccessScreen({
    super.key,
    required this.friendUsername,
    required this.primaryFrequency,
    required this.onOpenChat,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // ─── Success Icon ──────────────────────────────────────────
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VeilColors.signalGreenFaint,
                  border: Border.all(
                    color: VeilColors.signalGreen.withValues(alpha: 0.4), width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: VeilColors.signalGreen.withValues(alpha: 0.2),
                      blurRadius: 32,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(Icons.check_rounded,
                    color: VeilColors.signalGreen, size: 52),
              )
              .animate()
              .scale(begin: const Offset(0, 0), duration: 600.ms, curve: Curves.elasticOut)
              .then()
              .shimmer(duration: 1000.ms, color: VeilColors.signalGreen.withValues(alpha: 0.3)),

              const SizedBox(height: 40),

              // ─── Heading ───────────────────────────────────────────────
              Text(
                'Veil established!',
                style: VeilTypography.headlineLarge,
                textAlign: TextAlign.center,
              ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.1),

              const SizedBox(height: 12),

              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  text: 'Connected to ',
                  style: VeilTypography.bodyLarge,
                  children: [
                    TextSpan(
                      text: friendUsername,
                      style: VeilTypography.bodyLarge.copyWith(
                        color: VeilColors.purple,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ).animate(delay: 500.ms).fadeIn(),

              const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('📡 ', style: TextStyle(fontSize: 14)),
                  Text(
                    'Primary: ${primaryFrequency.toStringAsFixed(1)} MHz',
                    style: VeilTypography.bodyMedium.copyWith(color: VeilColors.purple),
                  ),
                ],
              ).animate(delay: 600.ms).fadeIn(),

              const SizedBox(height: 32),

              // ─── Info Cards ────────────────────────────────────────────
              ...[
                const _InfoCard(
                  icon: Icons.wifi_off_rounded,
                  label: 'Works without internet',
                  sub: 'Radio channel established',
                ),
                const _InfoCard(
                  icon: Icons.lock_rounded,
                  label: 'End-to-end encrypted',
                  sub: 'AES-256 + Ed25519 signatures',
                ),
                const _InfoCard(
                  icon: Icons.storage_rounded,
                  label: 'Zero data on servers',
                  sub: 'Pairing data destroyed',
                ),
              ].asMap().entries.map((e) =>
                e.value.animate(delay: Duration(milliseconds: 700 + e.key * 100))
                    .fadeIn().slideX(begin: 0.05)
              ),

              const Spacer(),

              // ─── CTA ───────────────────────────────────────────────────
              ElevatedButton.icon(
                onPressed: onOpenChat,
                icon: const Icon(Icons.chat_bubble_outline_rounded),
                label: const Text('Open Chat'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: VeilColors.purple,
                  foregroundColor: VeilColors.textPrimary,
                ),
              ).animate(delay: 1000.ms).fadeIn().slideY(begin: 0.2),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  const _InfoCard({required this.icon, required this.label, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: VeilColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VeilColors.surfaceBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: VeilColors.signalGreenFaint,
              ),
              child: Icon(icon, color: VeilColors.signalGreen, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: VeilTypography.labelLarge),
                  Text(sub, style: VeilTypography.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
