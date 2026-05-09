import 'package:flutter/material.dart';

/// Google "G" logo rendered with the official four-colour segments.
class GoogleLogo extends StatelessWidget {
  final double size;
  const GoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = size.width / 2;

    // Draw full circle background (white)
    canvas.drawCircle(
      Offset(cx, cy), r,
      Paint()..color = Colors.white,
    );

    // Clip everything to the circle
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r)));

    // Blue (top-left arc)
    _drawArc(canvas, cx, cy, r, -90, 90,   const Color(0xFF4285F4));
    // Red (bottom-right arc + extends to bottom-left)
    _drawArc(canvas, cx, cy, r, 0,   90,   const Color(0xFFEA4335));
    _drawArc(canvas, cx, cy, r, 90,  90,   const Color(0xFFFBBC05));
    // Green (bottom-left arc)
    _drawArc(canvas, cx, cy, r, 180, 90,   const Color(0xFF34A853));

    // White inner circle to form the "G" gap
    canvas.drawCircle(
      Offset(cx, cy), r * 0.58,
      Paint()..color = Colors.white,
    );

    // Blue horizontal bar of the "G"
    final barPaint = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(
      Rect.fromLTWH(cx, cy - r * 0.175, r, r * 0.35),
      barPaint,
    );
  }

  void _drawArc(Canvas canvas, double cx, double cy, double r,
      double startDeg, double sweepDeg, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    const deg2rad = 3.14159265 / 180;
    final path = Path()
      ..moveTo(cx, cy)
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy), radius: r),
        startDeg * deg2rad,
        sweepDeg * deg2rad,
        false,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
