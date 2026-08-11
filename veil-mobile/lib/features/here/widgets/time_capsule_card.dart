// Time Capsule Card — "On This Day" memory flashback banner

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../models/here_post.dart';

class TimeCapsuleCard extends StatelessWidget {
  final HerePost post;
  final VoidCallback onTap;

  const TimeCapsuleCard({
    super.key,
    required this.post,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: VeilColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: VeilColors.purpleLight.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 60,
                    height: 60,
                    child: Image.network(
                      post.photoUrl,
                      fit: BoxFit.cover,
                      // Show a shimmer-like placeholder while the image loads.
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: VeilColors.surfaceElevated,
                          child: const Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: VeilColors.purpleLight,
                              ),
                            ),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: VeilColors.surface,
                        child: const Icon(Icons.broken_image, size: 20, color: VeilColors.textMuted),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: VeilColors.purpleLight, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            'ON THIS DAY',
                            style: VeilTypography.labelSmall.copyWith(
                              color: VeilColors.purpleLight,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        post.caption.isNotEmpty ? post.caption : 'A memory from the past...',
                        style: VeilTypography.bodySmall.copyWith(
                          color: VeilColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('MMMM d, yyyy').format(post.createdAt),
                        style: VeilTypography.labelSmall.copyWith(
                          color: VeilColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: VeilColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
