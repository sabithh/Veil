// HERE Post Detail Screen — Retro full-screen Polaroid
// Photo is presented as a large centered Polaroid print on cream paper.
// A lined-notepad bottom sheet slides up with caption and metadata.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../bloc/here_bloc.dart';
import '../bloc/here_event.dart';
import '../models/here_post.dart';
import '../theme/retro_theme.dart';
import '../widgets/film_grain_overlay.dart';

class HerePostDetailScreen extends StatefulWidget {
  final HerePost post;
  final bool isOwnPost;
  final VoidCallback onBack;
  final VoidCallback? onDeleted;

  const HerePostDetailScreen({
    super.key,
    required this.post,
    required this.isOwnPost,
    required this.onBack,
    this.onDeleted,
  });

  @override
  State<HerePostDetailScreen> createState() => _HerePostDetailScreenState();
}

class _HerePostDetailScreenState extends State<HerePostDetailScreen>
    with SingleTickerProviderStateMixin {
  late final DraggableScrollableController _sheetController;
  late final AnimationController _fadeCtrl;

  // Deterministic tilt for the detail view (same formula as feed card)
  double get _tiltAngle {
    final code = widget.post.id.codeUnits.fold(0, (a, b) => a + b);
    final normalized = (code % 100) / 100.0;
    return (normalized - 0.5) * 0.04; // ±1.1°
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    _sheetController = DraggableScrollableController();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RetroColors.paper,
      body: FilmGrainOverlay(
        intensity: 0.28,
        child: Stack(
          children: [
            // ── Paper texture ─────────────────────────────────────────
            Positioned.fill(
              child: CustomPaint(painter: _PaperNoisePainter()),
            ),

            SafeArea(
              child: Column(
                children: [
                  _buildTopBar(),
                  Expanded(child: _buildPolaroidView()),
                ],
              ),
            ),

            // ── Lined notepad bottom sheet ────────────────────────────
            DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: 0.22,
              minChildSize: 0.14,
              maxChildSize: 0.52,
              snap: true,
              snapSizes: const [0.14, 0.22, 0.52],
              builder: (context, scrollCtrl) {
                return _buildNotepadSheet(scrollCtrl);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _buildStampButton(
            onTap: widget.onBack,
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                color: RetroColors.ink, size: 18),
          ).animate().fadeIn(delay: 100.ms).slideX(begin: -0.2),
          const Spacer(),
          if (widget.isOwnPost)
            _buildStampButton(
              onTap: () => _confirmDelete(context),
              child: const Icon(Icons.delete_outline_rounded,
                  color: RetroColors.filmRed, size: 18),
            ).animate().fadeIn(delay: 150.ms).slideX(begin: 0.2),
        ],
      ),
    );
  }

  Widget _buildPolaroidView() {
    return Center(
      child: FadeTransition(
        opacity: CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 8, 32, 140),
          child: Transform.rotate(
            angle: _tiltAngle,
            child: Container(
              decoration: BoxDecoration(
                color: RetroColors.polaroidWhite,
                borderRadius: BorderRadius.circular(3),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.30),
                    blurRadius: 24,
                    offset: const Offset(4, 8),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.10),
                    blurRadius: 48,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top border
                  const SizedBox(height: 12),
                  // Photo with warm tone + grain
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: AspectRatio(
                      aspectRatio: 1.0,
                      child: Stack(
                        children: [
                          ColorFiltered(
                            colorFilter: RetroColors.warmMatrix,
                            child: Hero(
                              tag: 'post_photo_${widget.post.id}',
                              child: Image.network(
                                widget.post.photoUrl,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                loadingBuilder: (ctx, child, p) {
                                  if (p == null) return child;
                                  return Container(
                                    color: RetroColors.paperDark,
                                    child: Center(
                                      child: CircularProgressIndicator(
                                        value: p.expectedTotalBytes != null
                                            ? p.cumulativeBytesLoaded /
                                                p.expectedTotalBytes!
                                            : null,
                                        color: RetroColors.filmBrown,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (ctx, e, st) => Container(
                                  color: RetroColors.paperDark,
                                  child: const Icon(
                                      Icons.image_not_supported_outlined,
                                      color: RetroColors.inkMuted),
                                ),
                              ),
                            ),
                          ),
                          // Grain on photo
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _QuickGrainPainter(
                                    seed: widget.post.id.hashCode),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Polaroid footer — username + date
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    child: Row(
                      children: [
                        Text('@${widget.post.username}',
                            style: RetroType.username),
                        const Spacer(),
                        Text(
                          DateFormat('MMM d, yyyy').format(widget.post.createdAt),
                          style: RetroType.timestamp,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotepadSheet(ScrollController scrollCtrl) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
      child: Container(
        decoration: BoxDecoration(
          color: RetroColors.polaroidWhite,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          border: const Border(
            top: BorderSide(color: RetroColors.paperBorder, width: 1),
            left: BorderSide(color: RetroColors.paperBorder, width: 0.5),
            right: BorderSide(color: RetroColors.paperBorder, width: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: CustomPaint(
          painter: _NotepadLinePainter(),
          child: ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            children: [
              // Drag handle
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  width: 32,
                  height: 3,
                  decoration: BoxDecoration(
                    color: RetroColors.paperBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Red margin line + username
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Red margin line (notepad style)
                  Container(
                    width: 2,
                    height: 44,
                    color: RetroColors.filmRed.withValues(alpha: 0.5),
                    margin: const EdgeInsets.only(right: 14),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('@${widget.post.username}',
                            style: RetroType.username),
                        Text(
                          DateFormat('MMMM d, yyyy • h:mm a')
                              .format(widget.post.createdAt),
                          style: RetroType.timestamp,
                        ),
                      ],
                    ),
                  ),
                  if (widget.post.visibility == 'list')
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: RetroColors.filmRed,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Text('CLOSE FRIENDS',
                          style: RetroType.filterLabel.copyWith(
                              color: RetroColors.inkWhite,
                              fontSize: 8,
                              letterSpacing: 1.5)),
                    ),
                ],
              ),

              // Caption
              if (widget.post.caption.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  widget.post.caption,
                  style: RetroType.caption.copyWith(fontSize: 13),
                ),
              ],

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStampButton({required Widget child, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: RetroColors.polaroidWhite,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: RetroColors.ink, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: RetroColors.ink.withValues(alpha: 0.18),
              offset: const Offset(2, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RetroColors.polaroidWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        title: Text('Delete this photo?',
            style: RetroType.username.copyWith(fontSize: 16)),
        content: Text(
            'This print will be permanently destroyed.',
            style: RetroType.caption),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('CANCEL', style: RetroType.stampLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('DESTROY',
                style: RetroType.stampLabel
                    .copyWith(color: RetroColors.filmRed)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<HereBloc>().add(HereDeletePost(widget.post.id));
      widget.onDeleted?.call();
    }
  }
}

class _QuickGrainPainter extends CustomPainter {
  final int seed;
  _QuickGrainPainter({required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(seed);
    final count = (size.width * size.height * 0.007).toInt();
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = rng.nextDouble() * 0.8 + 0.2;
      final a = rng.nextDouble() * 0.12 + 0.02;
      paint.color = rng.nextBool()
          ? Color.fromRGBO(0, 0, 0, a)
          : Color.fromRGBO(255, 255, 255, a * 0.5);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _QuickGrainPainter old) => old.seed != seed;
}

/// Draws horizontal ruled lines like a notepad page
class _NotepadLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = RetroColors.paperBorder.withValues(alpha: 0.45)
      ..strokeWidth = 0.7;

    const lineSpacing = 28.0;
    const startY = 80.0;
    var y = startY;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      y += lineSpacing;
    }
  }

  @override
  bool shouldRepaint(covariant _NotepadLinePainter old) => false;
}

class _PaperNoisePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(99);
    final paint = Paint()..style = PaintingStyle.fill;
    final count = (size.width * size.height * 0.003).toInt();
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final a = rng.nextDouble() * 0.05 + 0.01;
      paint.color = Color.fromRGBO(80, 60, 30, a);
      canvas.drawCircle(Offset(x, y), rng.nextDouble() * 0.6 + 0.2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PaperNoisePainter old) => false;
}
