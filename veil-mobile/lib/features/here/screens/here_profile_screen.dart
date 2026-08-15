// HERE Profile Screen — Enhanced with 5-segment pulse ring, status whisper, deck swipe, time capsule, and filter tabs

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/here_bloc.dart';
import '../bloc/here_event.dart';
import '../bloc/here_state.dart';
import '../models/here_post.dart';
import '../widgets/daily_pulse_avatar.dart';
import '../widgets/status_whisper_bar.dart';
import '../widgets/time_capsule_card.dart';
import '../widgets/polaroid_deck_view.dart';
import 'here_camera_screen.dart';
import '../../settings/widgets/edit_profile_modal.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_state.dart';


enum ProfileViewMode { grid, deck }
enum ProfileFilterCategory { all, closeFriends }

class HereProfileScreen extends StatefulWidget {
  final String? userId;          // null = current user
  final String? username;        // display name (used for other users)
  final VoidCallback? onCameraTap;
  final Function(HerePost post)? onPostTap;
  final VoidCallback? onBack;    // null for own profile (embedded tab)
  final VoidCallback? onSettingsTap;

  const HereProfileScreen({
    super.key,
    this.userId,
    this.username,
    this.onCameraTap,
    this.onPostTap,
    this.onBack,
    this.onSettingsTap,
  });

  @override
  State<HereProfileScreen> createState() => _HereProfileScreenState();
}

class _HereProfileScreenState extends State<HereProfileScreen> {
  ProfileViewMode _viewMode = ProfileViewMode.grid;
  ProfileFilterCategory _filterCategory = ProfileFilterCategory.all;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  void _loadPosts() {
    if (widget.userId != null) {
      context.read<HereBloc>().add(HereUserPostsLoadRequested(widget.userId!));
    } else {
      context.read<HereBloc>().add(const HereMyPostsLoadRequested());
    }
  }

  bool get _isOwnProfile => widget.userId == null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: SafeArea(
        child: BlocBuilder<HereBloc, HereState>(
          builder: (context, state) {
            List<HerePost> allPosts = [];
            int todayCount = 0;
            int maxDaily = 5;
            String username = widget.username ?? '';
            String statusWhisper = '';
            DateTime? statusWhisperUpdatedAt;
            HerePost? timeCapsulePost;
            String? avatarUrl;

            if (state is HereMyPostsLoaded) {
              allPosts = state.posts;
              todayCount = state.todayCount;
              maxDaily = state.maxDaily;
              statusWhisper = state.statusWhisper;
              statusWhisperUpdatedAt = state.statusWhisperUpdatedAt;
              timeCapsulePost = state.timeCapsulePost;
              avatarUrl = state.avatarUrl;
              // Prefer the username from AuthBloc for the current user
              final authState = context.read<AuthBloc>().state;
              if (authState is AuthAuthenticated) {
                username = authState.username;
              } else if (state.username != null && state.username!.isNotEmpty) {
                username = state.username!;
              } else if (allPosts.isNotEmpty && username.isEmpty) {
                username = allPosts.first.username;
              }
            } else if (state is HereUserPostsLoaded) {
              allPosts = state.posts;
              statusWhisper = state.statusWhisper;
              statusWhisperUpdatedAt = state.statusWhisperUpdatedAt;
              avatarUrl = state.avatarUrl;
              if (allPosts.isNotEmpty && username.isEmpty) {
                username = allPosts.first.username;
              }
            }

            final isLoading = state is HereLoading;

            // Filter posts based on tab
            final filteredPosts = _filterCategory == ProfileFilterCategory.closeFriends
                ? allPosts.where((p) => p.visibility == 'list').toList()
                : allPosts;

            return RefreshIndicator(
              color: VeilColors.purple,
              backgroundColor: VeilColors.surface,
              onRefresh: () async => _loadPosts(),
              child: CustomScrollView(
                slivers: [
                  // Header section
                  SliverToBoxAdapter(
                    child: _buildHeader(
                      username: username,
                      avatarUrl: avatarUrl,
                      postCount: allPosts.length,
                      todayCount: todayCount,
                      maxDaily: maxDaily,
                      statusWhisper: statusWhisper,
                      statusWhisperUpdatedAt: statusWhisperUpdatedAt,
                      timeCapsulePost: timeCapsulePost,
                    ),
                  ),

                  // View Controls & Tabs
                  if (!isLoading && allPosts.isNotEmpty)
                    SliverToBoxAdapter(child: _buildControlsBar()),

                  // Content Body (Grid vs Deck)
                  if (isLoading)
                    const SliverFillRemaining(
                      child: Center(
                        child: CircularProgressIndicator(
                          color: VeilColors.purple,
                          strokeWidth: 2,
                        ),
                      ),
                    )
                  else if (filteredPosts.isEmpty)
                    SliverFillRemaining(hasScrollBody: false, child: _buildEmpty())
                  else if (_viewMode == ProfileViewMode.deck)
                    SliverToBoxAdapter(
                      child: PolaroidDeckView(
                        posts: filteredPosts,
                        onPostTap: (post) => widget.onPostTap?.call(post),
                      ),
                    )
                  else
                    _buildGrid(filteredPosts),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader({
    required String username,
    String? avatarUrl,
    required int postCount,
    required int todayCount,
    required int maxDaily,
    required String statusWhisper,
    DateTime? statusWhisperUpdatedAt,
    HerePost? timeCapsulePost,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Navigation Row
          Row(
            children: [
              if (widget.onBack != null)
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: VeilColors.textPrimary),
                  onPressed: widget.onBack,
                ),
              if (!_isOwnProfile)
                Expanded(
                  child: Text(
                    username,
                    style: VeilTypography.titleMedium.copyWith(
                      color: VeilColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else 
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [Color(0xFF9F67FF), Color(0xFF7C3AED), Color(0xFF5B21B6)],
                        ).createShader(bounds),
                        child: Text(
                          'PROFILE',
                          style: VeilTypography.titleLarge.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@$username',
                        style: VeilTypography.labelMedium.copyWith(
                          color: VeilColors.purpleLight,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isOwnProfile && widget.onSettingsTap != null)
                  IconButton(
                    icon: const Icon(Icons.settings_outlined, color: VeilColors.textMuted, size: 22),
                    onPressed: widget.onSettingsTap,
                    tooltip: 'Settings',
                  ),
              ],
          ),
          const SizedBox(height: 16),

          // Avatar + Stats Row
          Row(
            children: [
              // 5-Segment Pulse Avatar with optional edit badge
              GestureDetector(
                onTap: _isOwnProfile ? () => _openEditProfileModal(context, username, statusWhisper, avatarUrl) : null,
                child: Stack(
                  children: [
                    DailyPulseAvatar(
                      username: username,
                      avatarUrl: avatarUrl,
                      todayCount: todayCount,
                      maxDaily: maxDaily,
                      size: 72,
                    ),
                    if (_isOwnProfile)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: VeilColors.purple,
                            shape: BoxShape.circle,
                            border: Border.all(color: VeilColors.background, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 12),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 24),

              // Stats
              _statColumn(postCount.toString(), 'Moments'),
              const SizedBox(width: 32),

              if (_isOwnProfile) ...[
                _statColumn(
                  '$todayCount/$maxDaily',
                  'Today',
                ),
              ],
            ],
          ),

          if (_isOwnProfile) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openEditProfileModal(context, username, statusWhisper, avatarUrl),
                icon: const Icon(Icons.edit_outlined, size: 16, color: VeilColors.purpleLight),
                label: Text(
                  'Edit Profile',
                  style: VeilTypography.labelMedium.copyWith(
                    color: VeilColors.purpleLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: VeilColors.purple),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Status Whisper (24h bio status)
          StatusWhisperBar(
            statusWhisper: statusWhisper,
            updatedAt: statusWhisperUpdatedAt,
            isOwnProfile: _isOwnProfile,
            onStatusUpdated: (newStatus) {
              context.read<HereBloc>().add(HereStatusWhisperUpdated(newStatus));
            },
          ),

          // Time Capsule Memory Flashback Card
          if (timeCapsulePost != null) ...[
            const SizedBox(height: 10),
            TimeCapsuleCard(
              post: timeCapsulePost,
              onTap: () => widget.onPostTap?.call(timeCapsulePost),
            ),
          ],

          // Camera capture action button for own profile
          if (_isOwnProfile && widget.onCameraTap != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: todayCount < maxDaily ? widget.onCameraTap : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    gradient: todayCount < maxDaily
                        ? VeilColors.purpleGradient
                        : null,
                    color: todayCount >= maxDaily ? VeilColors.surfaceBorder : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.camera_alt_rounded,
                        color: todayCount < maxDaily
                            ? Colors.white
                            : VeilColors.textMuted,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        todayCount < maxDaily
                            ? 'Capture a Moment'
                            : 'Daily Limit Reached (5/5)',
                        style: VeilTypography.labelMedium.copyWith(
                          color: todayCount < maxDaily
                              ? Colors.white
                              : VeilColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _statColumn(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: VeilTypography.titleMedium.copyWith(
            color: VeilColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: VeilTypography.labelSmall.copyWith(
            color: VeilColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildControlsBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          // Filter Tabs (All / Close Friends)
          if (_isOwnProfile) ...[
            _filterChip(
              label: 'All',
              category: ProfileFilterCategory.all,
              icon: Icons.grid_view_rounded,
            ),
            const SizedBox(width: 8),
            _filterChip(
              label: 'Close Friends',
              category: ProfileFilterCategory.closeFriends,
              icon: Icons.people_outline_rounded,
            ),
          ],

          const Spacer(),

          // View Mode Switcher (Grid vs Deck)
          Container(
            decoration: BoxDecoration(
              color: VeilColors.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VeilColors.surfaceBorder, width: 0.5),
            ),
            child: Row(
              children: [
                _viewModeButton(
                  icon: Icons.grid_on_rounded,
                  mode: ProfileViewMode.grid,
                  tooltip: 'Grid View',
                ),
                _viewModeButton(
                  icon: Icons.view_carousel_rounded,
                  mode: ProfileViewMode.deck,
                  tooltip: 'Polaroid Deck',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required ProfileFilterCategory category,
    required IconData icon,
  }) {
    final isSelected = _filterCategory == category;
    return GestureDetector(
      onTap: () => setState(() => _filterCategory = category),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? VeilColors.purpleFaint : VeilColors.surfaceElevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? VeilColors.purple : VeilColors.surfaceBorder,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 13,
              color: isSelected ? VeilColors.purpleLight : VeilColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: VeilTypography.labelSmall.copyWith(
                color: isSelected ? VeilColors.purpleLight : VeilColors.textMuted,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewModeButton({
    required IconData icon,
    required ProfileViewMode mode,
    required String tooltip,
  }) {
    final isSelected = _viewMode == mode;
    return IconButton(
      icon: Icon(
        icon,
        size: 18,
        color: isSelected ? VeilColors.purpleLight : VeilColors.textMuted,
      ),
      onPressed: () => setState(() => _viewMode = mode),
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: EdgeInsets.zero,
    );
  }

  Widget _buildGrid(List<HerePost> posts) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final post = posts[index];
            return GestureDetector(
              onTap: () => widget.onPostTap?.call(post),
              onLongPress: _isOwnProfile
                  ? () => _confirmDelete(context, post)
                  : null,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    post.photoUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: VeilColors.surfaceElevated,
                        child: const Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: VeilColors.purple,
                              strokeWidth: 1.5,
                            ),
                          ),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: VeilColors.surfaceElevated,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: VeilColors.textMuted,
                          size: 24,
                        ),
                      );
                    },
                  ),
                  if (post.visibility == 'list')
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock_outline,
                          size: 11,
                          color: VeilColors.purpleLight,
                        ),
                      ),
                    ),
                ],
              ),
            ).animate().fadeIn(
                  delay: Duration(milliseconds: 40 * (index % 6)),
                  duration: 200.ms,
                );
          },
          childCount: posts.length,
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: VeilColors.purpleFaint,
              ),
              child: const Icon(
                Icons.grid_on_rounded,
                color: VeilColors.purple,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _isOwnProfile ? 'No posts yet' : 'No visible posts',
              style: VeilTypography.titleMedium.copyWith(color: VeilColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              _isOwnProfile
                  ? 'Capture your first moment today!'
                  : 'This user hasn\'t shared any photos with you.',
              textAlign: TextAlign.center,
              style: VeilTypography.bodySmall.copyWith(color: VeilColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, HerePost post) async {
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
    }
  }

  void _openEditProfileModal(BuildContext context, String username, String statusWhisper, String? avatarUrl) {
    EditProfileModal.show(
      context,
      initialUsername: username,
      initialStatusWhisper: statusWhisper,
      avatarUrl: avatarUrl,
      onPhotoTap: () => _launchAvatarCamera(context),
    );
  }

  void _launchAvatarCamera(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => HereCameraScreen(
          todayPostCount: 0,
          maxDailyPosts: 999,
          onPhotoCaptured: (bytes) {
            Navigator.of(ctx).pop();
            context.read<HereBloc>().add(HereProfilePhotoUpdated(bytes));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Updating profile photo...'),
                backgroundColor: VeilColors.purple,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }
}
