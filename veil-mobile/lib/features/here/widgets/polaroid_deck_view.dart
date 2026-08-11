// Polaroid Deck View — Interactive 3D swipable Polaroid photo stack

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../models/here_post.dart';

class PolaroidDeckView extends StatefulWidget {
  final List<HerePost> posts;
  final Function(HerePost post) onPostTap;

  const PolaroidDeckView({
    super.key,
    required this.posts,
    required this.onPostTap,
  });

  @override
  State<PolaroidDeckView> createState() => _PolaroidDeckViewState();
}

class _PolaroidDeckViewState extends State<PolaroidDeckView> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.posts.isEmpty) return const SizedBox.shrink();

    final total = widget.posts.length;

    return Column(
      children: [
        // Counter indicator
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '${_currentIndex + 1} of $total moments',
            style: VeilTypography.labelSmall.copyWith(
              color: VeilColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // Stack Container
        SizedBox(
          height: 380,
          child: PageView.builder(
            itemCount: total,
            controller: PageController(viewportFraction: 0.8),
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final post = widget.posts[index];
              final isCurrent = index == _currentIndex;

              // Tilt cards slightly based on index
              final angle = (index % 3 == 0 ? 0.02 : (index % 2 == 0 ? -0.02 : 0.01));

              return Transform.rotate(
                angle: angle,
                child: AnimatedScale(
                  scale: isCurrent ? 1.0 : 0.92,
                  duration: const Duration(milliseconds: 250),
                  child: GestureDetector(
                    onTap: () => widget.onPostTap(post),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F5F2), // Polaroid paper white
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Photo Frame
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Container(
                                color: Colors.black,
                                width: double.infinity,
                                child: Image.network(
                                  post.photoUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Center(child: Icon(Icons.broken_image, color: Colors.white54)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Polaroid Footer / Caption
                          Text(
                            post.caption.isNotEmpty ? post.caption : 'Untitled Moment',
                            style: const TextStyle(
                              fontFamily: 'Courier',
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF222222),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '@${post.username}',
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 11,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              Text(
                                DateFormat('MMM d, yyyy').format(post.createdAt),
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
