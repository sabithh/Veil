// HERE Feed Screen — Dark purple glassmorphic theme

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/here_bloc.dart';
import '../bloc/here_event.dart';
import '../bloc/here_state.dart';
import '../widgets/here_post_card.dart';
import '../widgets/glassmorphic_card.dart';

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

class _HereFeedScreenState extends State<HereFeedScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _headerGlowController;
  late final Animation<double> _headerGlow;
  final ScrollController _scrollController = ScrollController();
  bool _headerCollapsed = false;

  @override
  void initState() {
    super.initState();
    context.read<HereBloc>().add(const HereFeedLoadRequested());

    _headerGlowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    _headerGlow = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _headerGlowController, curve: Curves.easeInOut),
    );

    _scrollController.addListener(() {
      final collapsed = _scrollController.offset > 10;
      if (collapsed != _headerCollapsed) {
        setState(() => _headerCollapsed = collapsed);
      }
    });
  }

  @override
  void dispose() {
    _headerGlowController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // ── Ambient Background Glow ──────────────────────────────
          Positioned(
            top: -80,
            left: -60,
            child: AnimatedBuilder(
              animation: _headerGlow,
              builder: (context, _) => Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      VeilColors.purple.withValues(alpha: 0.18 * _headerGlow.value),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: -80,
            child: AnimatedBuilder(
              animation: _headerGlow,
              builder: (context, _) => Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      VeilColors.purpleLight.withValues(alpha: 0.08 * _headerGlow.value),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Main Content ─────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                _buildGlassHeader(),
                Expanded(child: _buildFeed()),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildGlowPillFab(),
    );
  }

  Widget _buildGlassHeader() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: _headerCollapsed ? 20 : 0,
            sigmaY: _headerCollapsed ? 20 : 0,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: _headerCollapsed
                  ? Colors.black.withValues(alpha: 0.45)
                  : Colors.transparent,
              border: _headerCollapsed
                  ? Border(
                      bottom: BorderSide(
                        color: Colors.white.withValues(alpha: 0.08),
                        width: 0.5,
                      ),
                    )
                  : null,
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Row(
              children: [
                AnimatedBuilder(
                  animation: _headerGlow,
                  builder: (context, _) => ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        Color.lerp(const Color(0xFF9F67FF),
                            const Color(0xFFCCA4FF), _headerGlow.value)!,
                        Color.lerp(const Color(0xFF7C3AED),
                            const Color(0xFF9F67FF), _headerGlow.value)!,
                        const Color(0xFF5B21B6),
                      ],
                    ).createShader(bounds),
                    child: Text(
                      'HERE',
                      style: VeilTypography.headlineLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        fontSize: 28,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: widget.onCameraTap,
                  child: GlassmorphicCard(
                    borderRadius: BorderRadius.circular(14),
                    padding: const EdgeInsets.all(10),
                    opacity: 0.15,
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      color: VeilColors.textPrimary,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeed() {
    return BlocBuilder<HereBloc, HereState>(
      builder: (context, state) {
        if (state is HereLoading) return _buildShimmerFeed();
        if (state is HereError) return _buildError(state.message);

        if (state is HereFeedLoaded) {
          if (state.posts.isEmpty) return _buildEmptyFeed();

          return RefreshIndicator(
            color: VeilColors.purple,
            backgroundColor: VeilColors.surface,
            onRefresh: () async {
              context.read<HereBloc>().add(const HereFeedLoadRequested());
            },
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.only(bottom: 100),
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

  Widget _buildShimmerFeed() {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          height: MediaQuery.of(context).size.width * 5 / 4,
          decoration: BoxDecoration(
            color: VeilColors.surfaceElevated,
            borderRadius: BorderRadius.circular(24),
          ),
        )
            .animate(onPlay: (c) => c.repeat())
            .shimmer(
              duration: 1400.ms,
              color: VeilColors.purple.withValues(alpha: 0.06),
              angle: 45,
            );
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
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    VeilColors.purple.withValues(alpha: 0.3),
                    VeilColors.purpleFaint,
                  ],
                ),
                border: Border.all(
                  color: VeilColors.purple.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: VeilColors.purple,
                size: 38,
              ),
            )
                .animate()
                .scale(delay: 200.ms, duration: 400.ms, curve: Curves.elasticOut),
            const SizedBox(height: 22),
            Text(
              'No moments yet',
              style: VeilTypography.titleMedium.copyWith(
                color: VeilColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ).animate().fadeIn(delay: 300.ms),
            const SizedBox(height: 10),
            Text(
              'Your friends\' HERE photos will show up here.\nCapture a moment to get started!',
              textAlign: TextAlign.center,
              style: VeilTypography.bodySmall.copyWith(
                color: VeilColors.textSecondary,
                height: 1.6,
              ),
            ).animate().fadeIn(delay: 400.ms),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: widget.onCameraTap,
              child: GlassmorphicCard(
                borderRadius: BorderRadius.circular(30),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                tintColor: VeilColors.purple,
                opacity: 0.28,
                border: Border.all(
                  color: VeilColors.purpleLight.withValues(alpha: 0.5),
                  width: 1,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      'Take a Photo',
                      style: VeilTypography.labelLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(delay: 500.ms).slideY(begin: 0.1, end: 0),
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
            Text(message,
                textAlign: TextAlign.center,
                style: VeilTypography.bodySmall.copyWith(color: VeilColors.textSecondary)),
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

  Widget _buildGlowPillFab() {
    return AnimatedBuilder(
      animation: _headerGlow,
      builder: (context, _) => GestureDetector(
        onTap: widget.onCameraTap,
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              colors: [
                Color.lerp(VeilColors.purpleLight, const Color(0xFFCCA4FF),
                    _headerGlow.value * 0.5)!,
                VeilColors.purple,
                VeilColors.purpleDark,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: VeilColors.purple.withValues(
                    alpha: 0.45 + 0.2 * (_headerGlow.value - 0.6) / 0.4),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: VeilColors.purpleLight
                    .withValues(alpha: 0.2 * _headerGlow.value),
                blurRadius: 32,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text(
                'Capture',
                style: VeilTypography.labelLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().scale(delay: 500.ms, duration: 400.ms, curve: Curves.elasticOut);
  }
}
