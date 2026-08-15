// FilmGrainOverlay — draws random noise dots simulating 35mm film grain.
// Wrap any widget in this to add an analog texture layer.

import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class FilmGrainOverlay extends StatefulWidget {
  final Widget child;
  final double intensity;     // 0.0 – 1.0, default 0.35
  final bool animate;         // whether the grain shifts each frame (subtle)

  const FilmGrainOverlay({
    super.key,
    required this.child,
    this.intensity = 0.35,
    this.animate = false,
  });

  @override
  State<FilmGrainOverlay> createState() => _FilmGrainOverlayState();
}

class _FilmGrainOverlayState extends State<FilmGrainOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _seed = 0;

  @override
  void initState() {
    super.initState();
    _seed = DateTime.now().millisecondsSinceEpoch;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    if (widget.animate) {
      _controller.addListener(() {
        if (_controller.isCompleted) {
          setState(() => _seed = math.Random().nextInt(999999));
          _controller.reverse();
        } else if (_controller.isDismissed) {
          _controller.forward();
        }
      });
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _GrainPainter(
                seed: _seed,
                intensity: widget.intensity,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GrainPainter extends CustomPainter {
  final int seed;
  final double intensity;

  _GrainPainter({required this.seed, required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final dotCount = (size.width * size.height * intensity * 0.015).toInt();
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < dotCount; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final radius = rng.nextDouble() * 0.9 + 0.3;
      final alpha = (rng.nextDouble() * 0.18 + 0.04) * intensity;
      final dark = rng.nextBool();
      paint.color = dark
          ? Color.fromRGBO(0, 0, 0, alpha)
          : Color.fromRGBO(255, 255, 255, alpha * 0.6);
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GrainPainter old) => old.seed != seed;
}

/// A simpler version that just wraps a child with a static grain without state.
class StaticFilmGrain extends StatelessWidget {
  final Widget child;
  final double intensity;
  final int? seed;

  const StaticFilmGrain({
    super.key,
    required this.child,
    this.intensity = 0.3,
    this.seed,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _GrainPainter(
                seed: seed ?? 42,
                intensity: intensity,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
