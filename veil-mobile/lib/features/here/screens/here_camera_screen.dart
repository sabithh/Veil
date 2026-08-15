// HERE Camera Screen — Dark purple theme with triple-ring shutter,
// arc shot indicator, frosted glass controls, and flash capture effect

import 'dart:math' as math;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image/image.dart' as img;
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../widgets/glassmorphic_card.dart';

class HereCameraScreen extends StatefulWidget {
  final int todayPostCount;
  final int maxDailyPosts;
  final Function(Uint8List photoBytes) onPhotoCaptured;
  final VoidCallback onBack;

  const HereCameraScreen({
    super.key,
    required this.todayPostCount,
    required this.maxDailyPosts,
    required this.onPhotoCaptured,
    required this.onBack,
  });

  @override
  State<HereCameraScreen> createState() => _HereCameraScreenState();
}

class _HereCameraScreenState extends State<HereCameraScreen>
    with TickerProviderStateMixin {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;
  bool _isCapturing = false;
  bool _isInitialized = false;
  String? _error;
  bool _showFlash = false;

  late final AnimationController _ringPulseController;
  late final Animation<double> _ringPulse;
  late final AnimationController _flipController;
  late final Animation<double> _flipAngle;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
    _initializeCamera();

    _ringPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _ringPulse = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _ringPulseController, curve: Curves.easeInOut),
    );

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAngle = Tween<double>(begin: 0, end: math.pi).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
    _flipController.addStatusListener((status) {
      if (status == AnimationStatus.completed) _flipController.reset();
    });
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = 'No cameras available');
        return;
      }
      _currentCameraIndex = _cameras
          .indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      if (_currentCameraIndex < 0) _currentCameraIndex = 0;
      await _setupCamera(_cameras[_currentCameraIndex]);
    } catch (e) {
      setState(() => _error = 'Camera initialization failed: $e');
    }
  }

  Future<void> _setupCamera(CameraDescription camera) async {
    _controller?.dispose();
    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() {
        _controller = controller;
        _isInitialized = true;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Camera failed: $e');
    }
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2) return;
    _flipController.forward();
    _currentCameraIndex = (_currentCameraIndex + 1) % _cameras.length;
    setState(() => _isInitialized = false);
    await _setupCamera(_cameras[_currentCameraIndex]);
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return;
    }

    if (widget.todayPostCount >= widget.maxDailyPosts) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Daily limit reached (${widget.maxDailyPosts}/${widget.maxDailyPosts})'),
        backgroundColor: VeilColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ));
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _isCapturing = true;
      _showFlash = true;
    });

    Future.delayed(const Duration(milliseconds: 120),
        () { if (mounted) setState(() => _showFlash = false); });

    try {
      final file = await _controller!.takePicture();
      Uint8List bytes = await file.readAsBytes();

      final isFront = _cameras.isNotEmpty &&
          _cameras[_currentCameraIndex].lensDirection ==
              CameraLensDirection.front;
      if (isFront) {
        final decoded = img.decodeImage(bytes);
        if (decoded != null) {
          final flipped = img.flipHorizontal(decoded);
          bytes = Uint8List.fromList(img.encodeJpg(flipped, quality: 90));
        }
      }

      widget.onPhotoCaptured(bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Capture failed: $e'),
          backgroundColor: VeilColors.danger,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _ringPulseController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── Camera Preview ───────────────────────────────────────
          if (_isInitialized && _controller != null)
            Positioned.fill(
              child: ClipRRect(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller!.value.previewSize?.height ?? 1,
                    height: _controller!.value.previewSize?.width ?? 1,
                    child: CameraPreview(_controller!),
                  ),
                ),
              ),
            )
          else if (_error != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(_error!,
                    textAlign: TextAlign.center,
                    style: VeilTypography.bodyMedium
                        .copyWith(color: VeilColors.danger)),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(
                  color: VeilColors.purple, strokeWidth: 2),
            ),

          // ── White Flash ──────────────────────────────────────────
          if (_showFlash)
            Positioned.fill(
              child: IgnorePointer(child: Container(color: Colors.white)),
            ),

          // ── Top Bar ─────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: widget.onBack,
                    child: GlassmorphicCard(
                      borderRadius: BorderRadius.circular(14),
                      padding: const EdgeInsets.all(10),
                      child: const Icon(Icons.close_rounded,
                          color: Colors.white, size: 22),
                    ),
                  ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.2),
                  const Spacer(),
                  if (widget.maxDailyPosts < 100)
                    _buildRemainingPill()
                        .animate()
                        .fadeIn(delay: 150.ms),
                ],
              ),
            ),
          ),

          // ── Bottom Controls ──────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: _buildBottomControls(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemainingPill() {
    final remaining = widget.maxDailyPosts - widget.todayPostCount;
    final isOut = remaining <= 0;
    return GlassmorphicCard(
      borderRadius: BorderRadius.circular(22),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      tintColor: isOut ? VeilColors.danger : null,
      opacity: isOut ? 0.3 : 0.18,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOut ? Icons.block_rounded : Icons.photo_camera_rounded,
            color: Colors.white,
            size: 14,
          ),
          const SizedBox(width: 6),
          Text(
            isOut ? 'Limit reached' : '$remaining of ${widget.maxDailyPosts} left',
            style: VeilTypography.labelSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    final remaining = widget.maxDailyPosts - widget.todayPostCount;

    return Container(
      padding: const EdgeInsets.fromLTRB(36, 20, 36, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.black.withValues(alpha: 0.85),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 56),

          // ── Triple-ring Shutter ──────────────────────────────────
          GestureDetector(
            onTap: _capturePhoto,
            child: AnimatedBuilder(
              animation: _ringPulse,
              builder: (context, _) {
                return SizedBox(
                  width: 88,
                  height: 88,
                  child: CustomPaint(
                    painter: _ShotArcPainter(
                      remaining: remaining.clamp(0, widget.maxDailyPosts),
                      total: widget.maxDailyPosts,
                      pulseValue: _ringPulse.value,
                      isCapturing: _isCapturing,
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: _isCapturing ? 56 : 64,
                        height: _isCapturing ? 56 : 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: _isCapturing ? 3 : 4,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isCapturing
                                  ? VeilColors.danger
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ).animate()
              .scale(delay: 300.ms, duration: 400.ms, curve: Curves.elasticOut),

          // ── Flip Camera ──────────────────────────────────────────
          GestureDetector(
            onTap: _cameras.length > 1 ? _flipCamera : null,
            child: AnimatedBuilder(
              animation: _flipAngle,
              builder: (context, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.rotationY(_flipAngle.value),
                child: child,
              ),
              child: GlassmorphicCard(
                borderRadius: BorderRadius.circular(18),
                padding: const EdgeInsets.all(14),
                opacity: _cameras.length > 1 ? 0.18 : 0.08,
                child: Icon(
                  Icons.flip_camera_ios_rounded,
                  color: _cameras.length > 1 ? Colors.white : Colors.white30,
                  size: 26,
                ),
              ),
            ),
          ).animate().fadeIn(delay: 400.ms),
        ],
      ),
    );
  }
}

class _ShotArcPainter extends CustomPainter {
  final int remaining;
  final int total;
  final double pulseValue;
  final bool isCapturing;

  _ShotArcPainter({
    required this.remaining,
    required this.total,
    required this.pulseValue,
    required this.isCapturing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (total <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;

    const gap = 0.15;
    final totalGap = gap * total;
    final sweep = (2 * math.pi - totalGap) / total;
    var start = -math.pi / 2 + gap / 2;

    final usedPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final glowPaint = Paint()
      ..color = (isCapturing ? VeilColors.danger : VeilColors.purpleLight)
          .withValues(alpha: 0.5 * pulseValue)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    for (var i = 0; i < total; i++) {
      final isActive = i < remaining;
      final rect = Rect.fromCircle(center: center, radius: radius);
      if (isActive) {
        canvas.drawArc(rect, start, sweep, false, glowPaint);
        canvas.drawArc(rect, start, sweep, false, activePaint);
      } else {
        canvas.drawArc(rect, start, sweep, false, usedPaint);
      }
      start += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _ShotArcPainter old) =>
      old.remaining != remaining ||
      (old.pulseValue - pulseValue).abs() > 0.01 ||
      old.isCapturing != isCapturing;
}
