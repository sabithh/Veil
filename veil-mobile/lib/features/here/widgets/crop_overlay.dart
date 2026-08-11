// Crop Overlay — interactive crop rectangle with drag handles

import 'package:flutter/material.dart';
import '../../../theme/colors.dart';

class CropOverlay extends StatefulWidget {
  final Size imageSize;
  final Rect? initialCrop;
  final ValueChanged<Rect> onCropChanged;

  const CropOverlay({
    super.key,
    required this.imageSize,
    this.initialCrop,
    required this.onCropChanged,
  });

  @override
  State<CropOverlay> createState() => _CropOverlayState();
}

class _CropOverlayState extends State<CropOverlay> {
  late Rect _cropRect;
  _HandleType? _activeHandle;
  Offset? _panStart;
  Rect? _cropStart;
  static const double _handleSize = 24;
  static const double _minCropFraction = 0.1;

  @override
  void initState() {
    super.initState();
    _cropRect = widget.initialCrop ?? const Rect.fromLTWH(0.1, 0.1, 0.8, 0.8);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;

      // Convert normalised rect to pixel rect
      final pixelRect = Rect.fromLTWH(
        _cropRect.left * w,
        _cropRect.top * h,
        _cropRect.width * w,
        _cropRect.height * h,
      );

      return GestureDetector(
        onPanStart: (d) => _onPanStart(d, w, h),
        onPanUpdate: (d) => _onPanUpdate(d, w, h),
        onPanEnd: (_) => _onPanEnd(),
        // Clear gesture state if the pan is cancelled (e.g. incoming phone call).
        onPanCancel: _onPanCancel,
        child: CustomPaint(
          painter: _CropPainter(pixelRect),
          size: Size(w, h),
          child: Stack(
            children: [
              // Corner handles
              _handle(pixelRect.topLeft, _HandleType.topLeft),
              _handle(pixelRect.topRight, _HandleType.topRight),
              _handle(pixelRect.bottomLeft, _HandleType.bottomLeft),
              _handle(pixelRect.bottomRight, _HandleType.bottomRight),
            ],
          ),
        ),
      );
    });
  }

  Widget _handle(Offset position, _HandleType type) {
    return Positioned(
      left: position.dx - _handleSize / 2,
      top: position.dy - _handleSize / 2,
      child: Container(
        width: _handleSize,
        height: _handleSize,
        decoration: BoxDecoration(
          color: VeilColors.purple,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 4,
            ),
          ],
        ),
      ),
    );
  }

  void _onPanStart(DragStartDetails details, double w, double h) {
    final pos = details.localPosition;
    final pixelRect = Rect.fromLTWH(
      _cropRect.left * w,
      _cropRect.top * h,
      _cropRect.width * w,
      _cropRect.height * h,
    );

    // Check if near a handle — use half the visual size as the hit radius.
    const handleRadius = _handleSize / 2;
    if ((pos - pixelRect.topLeft).distance < handleRadius) {
      _activeHandle = _HandleType.topLeft;
    } else if ((pos - pixelRect.topRight).distance < handleRadius) {
      _activeHandle = _HandleType.topRight;
    } else if ((pos - pixelRect.bottomLeft).distance < handleRadius) {
      _activeHandle = _HandleType.bottomLeft;
    } else if ((pos - pixelRect.bottomRight).distance < handleRadius) {
      _activeHandle = _HandleType.bottomRight;
    } else if (pixelRect.contains(pos)) {
      _activeHandle = _HandleType.body;
    } else {
      _activeHandle = null;
    }

    _panStart = pos;
    _cropStart = _cropRect;
  }

  void _onPanUpdate(DragUpdateDetails details, double w, double h) {
    if (_activeHandle == null || _panStart == null || _cropStart == null) return;

    final dx = (details.localPosition.dx - _panStart!.dx) / w;
    final dy = (details.localPosition.dy - _panStart!.dy) / h;

    var newRect = _cropStart!;

    switch (_activeHandle!) {
      case _HandleType.topLeft:
        newRect = Rect.fromLTRB(
          (newRect.left + dx).clamp(0, newRect.right - _minCropFraction),
          (newRect.top + dy).clamp(0, newRect.bottom - _minCropFraction),
          newRect.right,
          newRect.bottom,
        );
        break;
      case _HandleType.topRight:
        newRect = Rect.fromLTRB(
          newRect.left,
          (newRect.top + dy).clamp(0, newRect.bottom - _minCropFraction),
          (newRect.right + dx).clamp(newRect.left + _minCropFraction, 1),
          newRect.bottom,
        );
        break;
      case _HandleType.bottomLeft:
        newRect = Rect.fromLTRB(
          (newRect.left + dx).clamp(0, newRect.right - _minCropFraction),
          newRect.top,
          newRect.right,
          (newRect.bottom + dy).clamp(newRect.top + _minCropFraction, 1),
        );
        break;
      case _HandleType.bottomRight:
        newRect = Rect.fromLTRB(
          newRect.left,
          newRect.top,
          (newRect.right + dx).clamp(newRect.left + _minCropFraction, 1),
          (newRect.bottom + dy).clamp(newRect.top + _minCropFraction, 1),
        );
        break;
      case _HandleType.body:
        final newLeft = (newRect.left + dx).clamp(0.0, 1.0 - newRect.width);
        final newTop = (newRect.top + dy).clamp(0.0, 1.0 - newRect.height);
        newRect = Rect.fromLTWH(newLeft, newTop, newRect.width, newRect.height);
        break;
    }

    setState(() => _cropRect = newRect);
  }

  void _onPanEnd() {
    widget.onCropChanged(_cropRect);
    _onPanCancel();
  }

  void _onPanCancel() {
    _activeHandle = null;
    _panStart = null;
    _cropStart = null;
  }
}

enum _HandleType { topLeft, topRight, bottomLeft, bottomRight, body }

class _CropPainter extends CustomPainter {
  final Rect cropRect;

  _CropPainter(this.cropRect);

  @override
  void paint(Canvas canvas, Size size) {
    // Dark overlay outside crop area
    final overlayPaint = Paint()..color = Colors.black.withValues(alpha: 0.6);

    // Top
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, cropRect.top), overlayPaint);
    // Bottom
    canvas.drawRect(Rect.fromLTRB(0, cropRect.bottom, size.width, size.height), overlayPaint);
    // Left
    canvas.drawRect(Rect.fromLTRB(0, cropRect.top, cropRect.left, cropRect.bottom), overlayPaint);
    // Right
    canvas.drawRect(Rect.fromLTRB(cropRect.right, cropRect.top, size.width, cropRect.bottom), overlayPaint);

    // Crop border
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRect(cropRect, borderPaint);

    // Rule of thirds grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;

    final thirdW = cropRect.width / 3;
    final thirdH = cropRect.height / 3;

    for (var i = 1; i <= 2; i++) {
      // Vertical lines
      canvas.drawLine(
        Offset(cropRect.left + thirdW * i, cropRect.top),
        Offset(cropRect.left + thirdW * i, cropRect.bottom),
        gridPaint,
      );
      // Horizontal lines
      canvas.drawLine(
        Offset(cropRect.left, cropRect.top + thirdH * i),
        Offset(cropRect.right, cropRect.top + thirdH * i),
        gridPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CropPainter oldDelegate) =>
      oldDelegate.cropRect != cropRect;
}
