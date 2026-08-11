// HERE Post Detail Screen — full-screen single post view

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/here_bloc.dart';
import '../bloc/here_event.dart';
import '../models/here_post.dart';

class HerePostDetailScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(child: _buildContent(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: VeilColors.textPrimary),
            onPressed: onBack,
          ),
          const Spacer(),
          if (isOwnPost)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: VeilColors.textPrimary),
              color: VeilColors.surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              onSelected: (value) {
                if (value == 'delete') {
                  _confirmDelete(context);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline, color: VeilColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Text('Delete Post',
                          style: VeilTypography.bodySmall
                              .copyWith(color: VeilColors.danger)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: VeilColors.purpleGradient,
                  ),
                  child: Center(
                    child: Text(
                      post.username.isNotEmpty
                          ? post.username[0].toUpperCase()
                          : '?',
                      style: VeilTypography.labelLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.username,
                      style: VeilTypography.labelLarge.copyWith(
                        color: VeilColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      _formatTimestamp(post.createdAt),
                      style: VeilTypography.labelSmall
                          .copyWith(color: VeilColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const Spacer(),
                if (post.visibility == 'list')
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: VeilColors.purpleFaint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline,
                            size: 14, color: VeilColors.purple),
                        const SizedBox(width: 4),
                        Text('Close Friends',
                            style: VeilTypography.labelSmall
                                .copyWith(color: VeilColors.purple, fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Photo
          Image.network(
            post.photoUrl,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return AspectRatio(
                aspectRatio: 4 / 5,
                child: Container(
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
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) {
              return AspectRatio(
                aspectRatio: 4 / 5,
                child: Container(
                  color: VeilColors.surfaceElevated,
                  child: const Center(
                    child: Icon(Icons.broken_image_outlined,
                        color: VeilColors.textMuted, size: 48),
                  ),
                ),
              );
            },
          ).animate().fadeIn(duration: 300.ms),

          // Caption
          if (post.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: '${post.username} ',
                      style: VeilTypography.bodyMedium.copyWith(
                        color: VeilColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: post.caption,
                      style: VeilTypography.bodyMedium.copyWith(
                        color: VeilColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Full timestamp
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Text(
              DateFormat('MMMM d, yyyy • h:mm a').format(post.createdAt),
              style: VeilTypography.labelSmall.copyWith(
                color: VeilColors.textMuted,
                fontSize: 11,
              ),
            ),
          ),
        ],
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

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        title: Text('Delete this post?', style: VeilTypography.titleMedium),
        content: Text(
          'This photo will be permanently removed.',
          style: VeilTypography.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: VeilColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<HereBloc>().add(HereDeletePost(post.id));
      onDeleted?.call();
    }
  }
}
