// HERE Post Card — Next-gen cinematic full-bleed card with glassmorphic overlays

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../models/here_post.dart';
import 'daily_pulse_avatar.dart';
import 'package:intl/intl.dart';

class HerePostCard extends StatefulWidget {
  final HerePost post;
  final VoidCallback? onUsernameTap;
  final VoidCallback? onPhotoTap;

  const HerePostCard({
    super.key,
    required this.post,
    this.onUsernameTap,
    this.onPhotoTap,
  });

  @override
  State<HerePostCard> createState() => _HerePostCardState();
}

class _HerePostCardState extends State<HerePostCard>
    with SingleTickerProviderStateMixin {
  bool _showSparkle = false;
  late final AnimationController _sparkleController;
  late final Animation<double> _sparkleScale;
  late final Animation<double> _sparkleFade;

  @override
  void initState() {
    super.initState();
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _sparkleScale = Tween<double>(begin: 0.0, end: 1.6).animate(
      CurvedAnimation(parent: _sparkleController, curve: Curves.easeOut),
    );
    _sparkleFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _sparkleController, curve: Curves.easeIn),
    );
    _sparkleController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) setState(() => _showSparkle = false);
        _sparkleController.reset();
      }
    });
  }

  @override
  void dispose() {
    _sparkleController.dispose();
    super.dispose();
  }

  void _triggerSparkle() {
    HapticFeedback.mediumImpact();
    setState(() => _showSparkle = true);
    _sparkleController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: VeilColors.purple.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: GestureDetector(
          onTap: widget.onPhotoTap,
          onLongPress: _triggerSparkle,
          child: Stack(
            children: [
              // ── Full-bleed Photo ─────────────────────────────────────────
              _buildPhoto(),

              // ── Top Glass Header ─────────────────────────────────────────
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _buildGlassHeader(),
              ),

              // ── Bottom Glass Info Bar ────────────────────────────────────
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildGlassFooter(),
              ),

              // ── Sparkle Burst Overlay ────────────────────────────────────
              if (_showSparkle)
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _sparkleController,
                      builder: (context, _) {
                        return Opacity(
                          opacity: _sparkleFade.value,
                          child: Transform.scale(
                            scale: _sparkleScale.value,
                            child: Center(
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      VeilColors.purpleLight.withValues(alpha: 0.9),
                                      VeilColors.purple.withValues(alpha: 0.4),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.06, end: 0);
  }

  Widget _buildPhoto() {
    return Hero(
      tag: 'post_photo_${widget.post.id}',
      child: AspectRatio(
        aspectRatio: 4 / 5,
        child: Image.network(
          widget.post.photoUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(
              color: VeilColors.surfaceElevated,
              child: Center(
                child: CircularProgressIndicator(
                  value: progress.expectedTotalBytes != null
                      ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                      : null,
                  color: VeilColors.purple,
                  strokeWidth: 2,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: VeilColors.surfaceElevated,
              child: const Center(
                child: Icon(Icons.broken_image_outlined,
                    color: VeilColors.textMuted, size: 48),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGlassHeader() {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.55),
                Colors.black.withValues(alpha: 0.0),
              ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          child: GestureDetector(
            onTap: widget.onUsernameTap,
            child: Row(
              children: [
                DailyPulseAvatar(
                  username: widget.post.username,
                  todayCount: 1,
                  maxDaily: 5,
                  size: 46,
                  isAnimated: true,
                  onTap: widget.onUsernameTap,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.post.username,
                        style: VeilTypography.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          shadows: [
                            const Shadow(color: Colors.black54, blurRadius: 6),
                          ],
                        ),
                      ),
                      Text(
                        _formatTimestamp(widget.post.createdAt),
                        style: VeilTypography.labelSmall.copyWith(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.post.visibility == 'list') _buildCloseFriendsBadge(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassFooter() {
    if (widget.post.caption.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(24),
        bottomRight: Radius.circular(24),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.72),
                Colors.black.withValues(alpha: 0.0),
              ],
            ),
          ),
          padding: const EdgeInsets.fromLTRB(14, 28, 14, 16),
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '${widget.post.username}  ',
                  style: VeilTypography.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    shadows: [
                      const Shadow(color: Colors.black54, blurRadius: 4),
                    ],
                  ),
                ),
                TextSpan(
                  text: widget.post.caption,
                  style: VeilTypography.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildCloseFriendsBadge() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: VeilColors.purple.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: VeilColors.purpleLight.withValues(alpha: 0.5),
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.people_outline, size: 12, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                'Close Friends',
                style: VeilTypography.labelSmall.copyWith(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d').format(dt);
  }
}
