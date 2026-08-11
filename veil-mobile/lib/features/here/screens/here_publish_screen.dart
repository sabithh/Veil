// HERE Publish Screen — caption, visibility settings, and post button

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/di/service_locator.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../friends/repository/friends_repository.dart';
import '../bloc/here_bloc.dart';
import '../bloc/here_event.dart';
import '../bloc/here_state.dart';
import '../widgets/word_counter_field.dart';
import '../widgets/friend_picker.dart';

class HerePublishScreen extends StatefulWidget {
  final List<int> editedPhotoBytes;
  final VoidCallback onPublished;
  final VoidCallback onBack;

  const HerePublishScreen({
    super.key,
    required this.editedPhotoBytes,
    required this.onPublished,
    required this.onBack,
  });

  @override
  State<HerePublishScreen> createState() => _HerePublishScreenState();
}

class _HerePublishScreenState extends State<HerePublishScreen> {
  final _captionController = TextEditingController();
  String _visibility = 'all'; // 'all' | 'list'
  Set<String> _selectedFriendIds = {};
  List<FriendListItem> _friends = [];
  bool _loadingFriends = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    setState(() => _loadingFriends = true);
    try {
      final repo = serviceLocator<FriendsRepository>();
      _friends = await repo.listFriends();
    } catch (_) {}
    if (mounted) setState(() => _loadingFriends = false);
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  bool get _canPost {
    if (!isWordCountWithinLimit(_captionController, 20)) return false;
    if (_visibility == 'list' && _selectedFriendIds.isEmpty) return false;
    return true;
  }

  void _publish() {
    if (!_canPost) return;
    context.read<HereBloc>().add(HereCreatePost(
          photoBytes: widget.editedPhotoBytes,
          caption: _captionController.text.trim(),
          visibility: _visibility,
          visibilityList: _selectedFriendIds.toList(),
        ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HereBloc, HereState>(
      listener: (context, state) {
        if (state is HerePostCreated) {
          widget.onPublished();
        }
        if (state is HereError) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(state.message),
            backgroundColor: VeilColors.danger,
            behavior: SnackBarBehavior.floating,
          ));
        }
      },
      child: Scaffold(
        backgroundColor: VeilColors.background,
        body: SafeArea(
          child: Column(
            children: [
              _buildTopBar(),
              Expanded(child: _buildContent()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: VeilColors.textPrimary),
            onPressed: widget.onBack,
          ),
          const Spacer(),
          Text('New Post',
              style: VeilTypography.titleMedium
                  .copyWith(color: VeilColors.textPrimary)),
          const Spacer(),
          BlocBuilder<HereBloc, HereState>(
            builder: (context, state) {
              final isPosting = state is HerePostCreating;
              return GestureDetector(
                onTap: isPosting ? null : _publish,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: _canPost && !isPosting
                        ? VeilColors.purpleGradient
                        : null,
                    color: _canPost && !isPosting ? null : VeilColors.surfaceBorder,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: isPosting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text('Post',
                          style: VeilTypography.labelMedium.copyWith(
                            color:
                                _canPost ? Colors.white : VeilColors.textMuted,
                            fontWeight: FontWeight.w600,
                          )),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo preview
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: Image.memory(
                  Uint8List.fromList(widget.editedPhotoBytes),
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ).animate().fadeIn(duration: 300.ms),

          const SizedBox(height: 24),

          // Caption
          Text('Caption',
              style: VeilTypography.labelLarge
                  .copyWith(color: VeilColors.textPrimary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          WordCounterField(
            maxWords: 20,
            controller: _captionController,
            hintText: 'Describe this moment...',
          ),

          const SizedBox(height: 24),

          // Visibility
          Text('Who can see this?',
              style: VeilTypography.labelLarge
                  .copyWith(color: VeilColors.textPrimary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),

          _visibilityOption(
            icon: Icons.public,
            title: 'All Friends',
            subtitle: 'Everyone in your friend list',
            value: 'all',
          ),
          const SizedBox(height: 8),
          _visibilityOption(
            icon: Icons.people_outline,
            title: 'Custom List',
            subtitle: 'Select specific friends',
            value: 'list',
          ),

          // Friend picker (when 'list' is selected)
          if (_visibility == 'list') ...[
            const SizedBox(height: 16),
            Container(
              height: 280,
              decoration: BoxDecoration(
                color: VeilColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: VeilColors.surfaceBorder, width: 0.5),
              ),
              padding: const EdgeInsets.all(12),
              child: _loadingFriends
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: VeilColors.purple, strokeWidth: 2))
                  : FriendPicker(
                      friends: _friends,
                      selectedIds: _selectedFriendIds,
                      onSelectionChanged: (ids) =>
                          setState(() => _selectedFriendIds = ids),
                    ),
            ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.05, end: 0),
          ],
        ],
      ),
    );
  }

  Widget _visibilityOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required String value,
  }) {
    final isSelected = _visibility == value;
    return GestureDetector(
      onTap: () => setState(() => _visibility = value),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? VeilColors.purpleFaint : VeilColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? VeilColors.purple : VeilColors.surfaceBorder,
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: isSelected ? VeilColors.purple : VeilColors.textSecondary,
                size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: VeilTypography.bodySmall.copyWith(
                        color: VeilColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      )),
                  Text(subtitle,
                      style: VeilTypography.labelSmall.copyWith(
                        color: VeilColors.textMuted,
                        fontSize: 11,
                      )),
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? VeilColors.purple : VeilColors.textMuted,
                  width: 2,
                ),
                color: isSelected ? VeilColors.purple : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
