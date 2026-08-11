// Veil Splash Screen — Simple & Premium

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../core/constants/app_constants.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const SplashScreen({super.key, required this.onComplete});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);

    Future.delayed(AppConstants.splashDuration + const Duration(milliseconds: 800), () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08080C),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            // ── Logo with breathing glow ─────────────────────────────────────
            AnimatedBuilder(
              animation: _glowController,
              builder: (context, child) {
                final glow = 0.4 + _glowController.value * 0.4;
                return Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: VeilColors.purple.withValues(alpha: glow),
                        blurRadius: 40,
                        spreadRadius: 6,
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: ClipOval(
                child: Image.asset(
                  'assets/branding/new_app_icon.jpg',
                  width: 88,
                  height: 88,
                  fit: BoxFit.cover,
                ),
              ),
            )
            .animate()
            .fadeIn(duration: 700.ms)
            .scale(
              begin: const Offset(0.85, 0.85),
              end: const Offset(1.0, 1.0),
              duration: 700.ms,
              curve: Curves.easeOut,
            ),

            const SizedBox(height: 28),

            // ── App Name ────────────────────────────────────────────────────
            Text(
              'VEIL',
              style: VeilTypography.displayLarge.copyWith(
                fontSize: 42,
                fontWeight: FontWeight.w800,
                letterSpacing: 16,
                color: VeilColors.textPrimary,
              ),
            )
            .animate(delay: 300.ms)
            .fadeIn(duration: 600.ms)
            .slideY(begin: 0.15, end: 0, curve: Curves.easeOut),

            const SizedBox(height: 8),

            // ── Tagline ─────────────────────────────────────────────────────
            Text(
              'Uncompromised Privacy',
              style: VeilTypography.labelSmall.copyWith(
                color: VeilColors.textMuted,
                letterSpacing: 3.5,
                fontSize: 11,
              ),
            )
            .animate(delay: 550.ms)
            .fadeIn(duration: 600.ms),

            const SizedBox(height: 20),

            // ── Thin accent line ────────────────────────────────────────────
            Container(
              width: 36,
              height: 1,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    VeilColors.purple,
                    Colors.transparent,
                  ],
                ),
              ),
            )
            .animate(delay: 700.ms)
            .fadeIn(duration: 400.ms)
            .scaleX(begin: 0, end: 1, curve: Curves.easeOut),

            const SizedBox(height: 48),

            // ── Loading Dots ─────────────────────────────────────────────────
            AnimatedBuilder(
              animation: _glowController,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final t = (_glowController.value + i * 0.33) % 1.0;
                    final opacity = (math.sin(t * math.pi)).clamp(0.15, 1.0);
                    return Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: VeilColors.purple.withValues(alpha: opacity),
                        boxShadow: [
                          BoxShadow(
                            color: VeilColors.purple.withValues(alpha: opacity * 0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    );
                  }),
                );
              },
            )
            .animate(delay: 900.ms)
            .fadeIn(duration: 500.ms),

          ],
        ),
      ),
    );
  }
}
