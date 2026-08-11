// Daily Pulse Avatar — User avatar surrounded by a 5-segment glowing ring tracking today's posts

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class DailyPulseAvatar extends StatelessWidget {
  final String username;
  final String? avatarUrl;
  final int todayCount;
  final int maxDaily;
  final double size;
  final VoidCallback? onTap;

  const DailyPulseAvatar({
    super.key,
    required this.username,
    this.avatarUrl,
    required this.todayCount,
    this.maxDaily = 5,
    this.size = 72,
    this.onTap,
  });

  Widget _buildFallback() {
    return Center(
      child: Text(
        username.isNotEmpty ? username[0].toUpperCase() : '?',
        style: VeilTypography.headlineSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.38,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: CustomPaint(
        painter: _PulseRingPainter(
          todayCount: todayCount.clamp(0, maxDaily),
          totalSegments: maxDaily,
        ),
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(6), // padding inside ring
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: VeilColors.purpleGradient,
            ),
            child: ClipOval(
              child: (avatarUrl != null && avatarUrl!.isNotEmpty)
                  ? Image.network(
                      avatarUrl!,
                      fit: BoxFit.cover,
                      width: size,
                      height: size,
                      errorBuilder: (_, __, ___) => _buildFallback(),
                    )
                  : _buildFallback(),
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseRingPainter extends CustomPainter {
  final int todayCount;
  final int totalSegments;

  _PulseRingPainter({
    required this.todayCount,
    required this.totalSegments,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    const gapAngle = 0.15; // Gap between segments in radians
    final totalGap = gapAngle * totalSegments;
    final segmentAngle = (2 * math.pi - totalGap) / totalSegments;

    // Start from top (-pi / 2)
    var startAngle = -math.pi / 2 + gapAngle / 2;

    final inactivePaint = Paint()
      ..color = VeilColors.surfaceBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = VeilColors.purple
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);

    final glowPaint = Paint()
      ..color = VeilColors.purpleLight.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (var i = 0; i < totalSegments; i++) {
      final isActive = i < todayCount;
      final rect = Rect.fromCircle(center: center, radius: radius);

      if (isActive) {
        // Draw glow layer behind
        canvas.drawArc(rect, startAngle, segmentAngle, false, glowPaint);
        // Draw active segment
        canvas.drawArc(rect, startAngle, segmentAngle, false, activePaint);
      } else {
        // Draw inactive segment
        canvas.drawArc(rect, startAngle, segmentAngle, false, inactivePaint);
      }

      startAngle += segmentAngle + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _PulseRingPainter oldDelegate) {
    return oldDelegate.todayCount != todayCount ||
        oldDelegate.totalSegments != totalSegments;
  }
}
