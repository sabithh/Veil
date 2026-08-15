// Daily Pulse Avatar — User avatar surrounded by an animated 5-segment glowing ring
// tracking today's posts. Active segments pulse with a sine-wave opacity animation.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class DailyPulseAvatar extends StatefulWidget {
  final String username;
  final String? avatarUrl;
  final int todayCount;
  final int maxDaily;
  final double size;
  final VoidCallback? onTap;
  final bool isAnimated;

  const DailyPulseAvatar({
    super.key,
    required this.username,
    this.avatarUrl,
    required this.todayCount,
    this.maxDaily = 5,
    this.size = 72,
    this.onTap,
    this.isAnimated = true,
  });

  @override
  State<DailyPulseAvatar> createState() => _DailyPulseAvatarState();
}

class _DailyPulseAvatarState extends State<DailyPulseAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _pulseAnimation = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    if (widget.isAnimated && widget.todayCount > 0) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(DailyPulseAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnimated && widget.todayCount > 0) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildFallback() {
    return Center(
      child: Text(
        widget.username.isNotEmpty ? widget.username[0].toUpperCase() : '?',
        style: VeilTypography.headlineSmall.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: widget.size * 0.38,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return CustomPaint(
            painter: _PulseRingPainter(
              todayCount: widget.todayCount.clamp(0, widget.maxDaily),
              totalSegments: widget.maxDaily,
              glowOpacity: widget.isAnimated ? _pulseAnimation.value : 1.0,
            ),
            child: child,
          );
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          padding: const EdgeInsets.all(6),
          child: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: VeilColors.purpleGradient,
            ),
            child: ClipOval(
              child: (widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty)
                  ? Image.network(
                      widget.avatarUrl!,
                      fit: BoxFit.cover,
                      width: widget.size,
                      height: widget.size,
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
  final double glowOpacity;

  _PulseRingPainter({
    required this.todayCount,
    required this.totalSegments,
    this.glowOpacity = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    const gapAngle = 0.15;
    final totalGap = gapAngle * totalSegments;
    final segmentAngle = (2 * math.pi - totalGap) / totalSegments;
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
      ..color = VeilColors.purpleLight.withValues(alpha: 0.55 * glowOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    for (var i = 0; i < totalSegments; i++) {
      final isActive = i < todayCount;
      final rect = Rect.fromCircle(center: center, radius: radius);

      if (isActive) {
        canvas.drawArc(rect, startAngle, segmentAngle, false, glowPaint);
        canvas.drawArc(rect, startAngle, segmentAngle, false, activePaint);
      } else {
        canvas.drawArc(rect, startAngle, segmentAngle, false, inactivePaint);
      }

      startAngle += segmentAngle + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _PulseRingPainter oldDelegate) {
    return oldDelegate.todayCount != todayCount ||
        oldDelegate.totalSegments != totalSegments ||
        (oldDelegate.glowOpacity - glowOpacity).abs() > 0.01;
  }
}
