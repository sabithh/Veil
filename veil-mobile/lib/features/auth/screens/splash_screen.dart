// Veil Splash Screen
// Fade-in wordmark with animated signal wave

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
  late final AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    Future.delayed(AppConstants.splashDuration, () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 2),

            // ─── Wordmark ──────────────────────────────────────────────────────
            Text(
              'veil',
              style: VeilTypography.wordmark.copyWith(
                fontSize: 52,
                letterSpacing: -2,
              ),
            )
            .animate()
            .fadeIn(duration: 600.ms, curve: Curves.easeOut)
            .slideY(begin: 0.1, end: 0, duration: 600.ms),

            const SizedBox(height: 8),

            Text('No internet. No trace. Just connection.', style: VeilTypography.tagline)
            .animate(delay: 400.ms)
            .fadeIn(duration: 600.ms),

            const SizedBox(height: 48),

            // ─── Signal Wave Animation ────────────────────────────────────────
            _SignalWaveWidget(controller: _waveController)
            .animate(delay: 600.ms)
            .fadeIn(duration: 400.ms),

            const Spacer(flex: 3),

            // ─── Version ──────────────────────────────────────────────────────
            Text('v1.0.0', style: VeilTypography.labelSmall)
            .animate(delay: 800.ms)
            .fadeIn(),

            const SizedBox(height: 8),

            Text(
              'Developed by Barghah',
              style: VeilTypography.labelSmall.copyWith(
                color: VeilColors.purple.withValues(alpha: 0.6),
                letterSpacing: 0.4,
              ),
            )
            .animate(delay: 1000.ms)
            .fadeIn(),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

// ─── Signal Wave Widget ───────────────────────────────────────────────────────

class _SignalWaveWidget extends StatelessWidget {
  final AnimationController controller;
  const _SignalWaveWidget({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return SizedBox(
          width: 120,
          height: 40,
          child: CustomPaint(
            painter: _WavePainter(
              progress: controller.value,
              color: VeilColors.purple,
            ),
          ),
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final Color color;
  _WavePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const barCount = 7;
    final barWidth = size.width / (barCount * 2);
    final gap = barWidth;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = barWidth;

    for (int i = 0; i < barCount; i++) {
      final phase = (progress + i / barCount) % 1.0;
      // Sine wave height
      final heightFactor = 0.2 + 0.8 * _sineEase(phase);
      final barHeight = size.height * heightFactor;
      final x = gap + i * (barWidth + gap) + barWidth / 2;
      final y1 = (size.height - barHeight) / 2;
      final y2 = y1 + barHeight;

      // Glow effect
      paint.color = color.withValues(alpha: 0.2);
      paint.strokeWidth = barWidth + 4;
      canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);

      paint.color = color;
      paint.strokeWidth = barWidth;
      canvas.drawLine(Offset(x, y1), Offset(x, y2), paint);
    }
  }

  double _sineEase(double t) {
    return (1 - (t * 2 - 1) * (t * 2 - 1));
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.progress != progress;
}
