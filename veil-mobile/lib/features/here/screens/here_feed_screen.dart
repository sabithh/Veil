// HERE Feed Screen — main photo feed showing friends' posts

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/here_bloc.dart';
import '../bloc/here_event.dart';
import '../bloc/here_state.dart';
import '../widgets/here_post_card.dart';

class HereFeedScreen extends StatefulWidget {
  final VoidCallback onCameraTap;
  final Function(String userId, String username) onUsernameTap;
  final Function(String postId) onPostTap;

  const HereFeedScreen({
    super.key,
    required this.onCameraTap,
    required this.onUsernameTap,
    required this.onPostTap,
  });

  @override
  State<HereFeedScreen> createState() => _HereFeedScreenState();
}

class _HereFeedScreenState extends State<HereFeedScreen> {
  @override
  void initState() {
    super.initState();
    context.read<HereBloc>().add(const HereFeedLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildFeed()),
          ],
        ),
      ),
      floatingActionButton: _buildFab(),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF9F67FF), Color(0xFF7C3AED), Color(0xFF5B21B6)],
            ).createShader(bounds),
            child: Text(
              'HERE',
              style: VeilTypography.headlineLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.camera_alt_outlined, color: VeilColors.textPrimary),
            onPressed: widget.onCameraTap,
            tooltip: 'Take a photo',
          ),
        ],
      ),
    );
  }

  Widget _buildFeed() {
    return BlocBuilder<HereBloc, HereState>(
      builder: (context, state) {
        if (state is HereLoading) {
          return const Center(
            child: CircularProgressIndicator(color: VeilColors.purple, strokeWidth: 2),
          );
        }

        if (state is HereError) {
          return _buildError(state.message);
        }

        if (state is HereFeedLoaded) {
          if (state.posts.isEmpty) {
            return _buildEmptyFeed();
          }

          return RefreshIndicator(
            color: VeilColors.purple,
            backgroundColor: VeilColors.surface,
            onRefresh: () async {
              context.read<HereBloc>().add(const HereFeedLoadRequested());
            },
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: state.posts.length,
              itemBuilder: (context, index) {
                final post = state.posts[index];
                return HerePostCard(
                  post: post,
                  onUsernameTap: () =>
                      widget.onUsernameTap(post.userId, post.username),
                  onPhotoTap: () => widget.onPostTap(post.id),
                );
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildEmptyFeed() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: VeilColors.purpleFaint,
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: VeilColors.purple,
                size: 36,
              ),
            ).animate().scale(delay: 200.ms, duration: 400.ms),
            const SizedBox(height: 20),
            Text(
              'No moments yet',
              style: VeilTypography.titleMedium.copyWith(
                color: VeilColors.textPrimary,
              ),
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 8),
            Text(
              'Your friends\' HERE photos will show up here.\nCapture a moment to get started!',
              textAlign: TextAlign.center,
              style: VeilTypography.bodySmall.copyWith(
                color: VeilColors.textSecondary,
                height: 1.5,
              ),
            ).animate().fadeIn(delay: 400.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: VeilColors.danger, size: 40),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: VeilTypography.bodySmall.copyWith(color: VeilColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () =>
                  context.read<HereBloc>().add(const HereFeedLoadRequested()),
              child: const Text('Retry', style: TextStyle(color: VeilColors.purple)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFab() {
    return FloatingActionButton(
      onPressed: widget.onCameraTap,
      backgroundColor: VeilColors.purple,
      elevation: 8,
      child: const Icon(Icons.camera_alt_rounded, color: Colors.white),
    ).animate().scale(delay: 500.ms, duration: 300.ms);
  }
}
