// HERE Post Card — feed card showing user, photo, caption, timestamp, and Pulse feature

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../models/here_post.dart';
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

class _HerePostCardState extends State<HerePostCard> {
  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VeilColors.surfaceBorder, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── User Header ──────────────────────────────────────────────────
          _buildHeader(),
          // ── Photo ────────────────────────────────────────────────────────
          _buildPhoto(),
          // ── Caption ──────────────────────────────────────────────────────
          if (widget.post.caption.isNotEmpty) _buildCaption(),
          // ── Timestamp ────────────────────────────────────────────────────
          _buildTimestamp(),
          const SizedBox(height: 12),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.05, end: 0);
  }

  Widget _buildHeader() {
    return GestureDetector(
      onTap: widget.onUsernameTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // Avatar circle
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: VeilColors.purpleGradient,
              ),
              child: Center(
                child: Text(
                  widget.post.username.isNotEmpty
                      ? widget.post.username[0].toUpperCase()
                      : '?',
                  style: VeilTypography.labelMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.post.username,
                style: VeilTypography.labelLarge.copyWith(
                  color: VeilColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // Visibility indicator
            if (widget.post.visibility == 'list')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: VeilColors.purpleFaint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.people_outline, size: 12, color: VeilColors.purple),
                    const SizedBox(width: 4),
                    Text(
                      'Close Friends',
                      style: VeilTypography.labelSmall.copyWith(
                        color: VeilColors.purple,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhoto() {
    return GestureDetector(
      onTap: widget.onPhotoTap,
      child: ClipRRect(
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: Image.network(
            widget.post.photoUrl,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                color: VeilColors.surfaceElevated,
                child: Center(
                  child: CircularProgressIndicator(
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                            loadingProgress.expectedTotalBytes!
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
      ),
    );
  }

  Widget _buildCaption() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '${widget.post.username} ',
              style: VeilTypography.bodySmall.copyWith(
                color: VeilColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextSpan(
              text: widget.post.caption,
              style: VeilTypography.bodySmall.copyWith(
                color: VeilColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimestamp() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Text(
        _formatTimestamp(widget.post.createdAt),
        style: VeilTypography.labelSmall.copyWith(
          color: VeilColors.textMuted,
          fontSize: 11,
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
