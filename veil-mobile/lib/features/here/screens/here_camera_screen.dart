// HERE Camera Screen — live camera capture, no gallery access

import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:image/image.dart' as img;
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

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

class _HereCameraScreenState extends State<HereCameraScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _currentCameraIndex = 0;
  bool _isCapturing = false;
  bool _isInitialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _error = 'No cameras available');
        return;
      }
      // Default to back camera
      _currentCameraIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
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
    _currentCameraIndex = (_currentCameraIndex + 1) % _cameras.length;
    setState(() => _isInitialized = false);
    await _setupCamera(_cameras[_currentCameraIndex]);
  }

  Future<void> _capturePhoto() async {
    if (_isCapturing || _controller == null || !_controller!.value.isInitialized) return;

    if (widget.todayPostCount >= widget.maxDailyPosts) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Daily limit reached (${widget.maxDailyPosts}/${widget.maxDailyPosts})'),
        backgroundColor: VeilColors.danger,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    setState(() => _isCapturing = true);

    try {
      final file = await _controller!.takePicture();
      Uint8List bytes = await file.readAsBytes();

      // Mirror the image if taken with front camera so the saved result
      // matches what the user saw in the preview (which was already flipped).
      final isFront = _cameras.isNotEmpty &&
          _cameras[_currentCameraIndex].lensDirection == CameraLensDirection.front;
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Camera preview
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
                  child: Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: VeilTypography.bodyMedium.copyWith(color: VeilColors.danger),
                  ),
                ),
              )
            else
              const Center(
                child: CircularProgressIndicator(color: VeilColors.purple, strokeWidth: 2),
              ),

            // Top bar
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildTopBar(),
            ),

            // Bottom controls
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildBottomControls(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final remaining = widget.maxDailyPosts - widget.todayPostCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black.withValues(alpha: 0.7), Colors.transparent],
        ),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: widget.onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 22),
            ),
          ),
          const Spacer(),

          // Daily count badge
          if (widget.maxDailyPosts < 100)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: remaining > 0
                    ? Colors.black.withValues(alpha: 0.3)
                    : VeilColors.danger.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$remaining/${widget.maxDailyPosts} left today',
                style: VeilTypography.labelSmall.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(40, 20, 40, 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Placeholder left
          const SizedBox(width: 48),

          // Shutter button
          GestureDetector(
            onTap: _capturePhoto,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isCapturing ? VeilColors.danger : Colors.white,
                ),
              ),
            ),
          ).animate(target: _isCapturing ? 1 : 0)
              .scale(begin: const Offset(1, 1), end: const Offset(0.9, 0.9), duration: 100.ms),

          // Flip camera
          GestureDetector(
            onTap: _cameras.length > 1 ? _flipCamera : null,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.flip_camera_ios_outlined,
                color: _cameras.length > 1 ? Colors.white : Colors.white30,
                size: 24,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
