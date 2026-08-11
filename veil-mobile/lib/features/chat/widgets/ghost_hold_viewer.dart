// Ghost Hold Viewer — Fullscreen overlay shown while the user holds their finger.
//
// Photo only visible while the dialog is open (i.e. finger held).
// An animated neon countdown ring burns around the screen edges.
// The image bytes are never written to disk.

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class GhostHoldViewer extends StatefulWidget {
  final Uint8List imageBytes;
  final int secondsLeft;

  const GhostHoldViewer({
    super.key,
    required this.imageBytes,
    required this.secondsLeft,
  });

  @override
  State<GhostHoldViewer> createState() => _GhostHoldViewerState();
}

class _GhostHoldViewerState extends State<GhostHoldViewer>
    with SingleTickerProviderStateMixin {
  late AnimationController _burnController;

  @override
  void initState() {
    super.initState();
    _burnController = AnimationController(
      vsync: this,
      duration: Duration(seconds: widget.secondsLeft),
    )..forward();

    _burnController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _burnController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Close on lift (both tap-up and long-press-end)
      onTapUp:         (_) => Navigator.of(context).pop(),
      onLongPressEnd:  (_) => Navigator.of(context).pop(),
      child: Material(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ── Photo ────────────────────────────────────────────────────────
            Center(
              child: Image.memory(
                widget.imageBytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ).animate().fadeIn(duration: 150.ms),
            ),

            // ── Vignette border burn ring (animated neon glow) ────────────
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _burnController,
                builder: (_, __) {
                  return CustomPaint(
                    painter: _BurnRingPainter(
                      progress: _burnController.value,
                      secondsLeft:
                          ((1.0 - _burnController.value) * widget.secondsLeft)
                              .round(),
                    ),
                  );
                },
              ),
            ),

            // ── Top overlay: "Hold to see • Xs left" ─────────────────────
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _burnController,
                builder: (_, __) {
                  final secsLeft =
                      ((1.0 - _burnController.value) * widget.secondsLeft)
                          .ceil();
                  return Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.local_fire_department_rounded,
                                color: Colors.orange, size: 16),
                            const SizedBox(width: 6),
                            Text(
                              'Ghost Photo • ${secsLeft}s left',
                              style: VeilTypography.labelSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Release to close',
                        style: VeilTypography.labelSmall.copyWith(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Custom burn ring painter ─────────────────────────────────────────────────

class _BurnRingPainter extends CustomPainter {
  final double progress; // 0.0 = fresh, 1.0 = burned out
  final int secondsLeft;

  const _BurnRingPainter({required this.progress, required this.secondsLeft});

  @override
  void paint(Canvas canvas, Size size) {
    // Interpolate ring color from purple → orange → red as time runs out
    final Color ringColor = Color.lerp(
      VeilColors.purple,
      const Color(0xFFFF3B30),
      progress,
    )!;

    final borderWidth = 4.0 + (progress * 8.0); // thickens as time runs out
    final glowBlur    = 8.0 + (progress * 16.0);

    // Glow outer layer
    final glowPaint = Paint()
      ..color = ringColor.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth + glowBlur
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowBlur);

    // Solid inner edge
    final solidPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(rect, Radius.zero);

    canvas.drawRRect(rrect, glowPaint);
    canvas.drawRRect(rrect, solidPaint);
  }

  @override
  bool shouldRepaint(covariant _BurnRingPainter old) =>
      old.progress != progress;
}
