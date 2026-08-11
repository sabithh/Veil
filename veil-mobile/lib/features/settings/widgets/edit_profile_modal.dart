import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../here/bloc/here_bloc.dart';
import '../../here/bloc/here_event.dart';
import '../../here/bloc/here_state.dart';
import '../../here/widgets/daily_pulse_avatar.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class EditProfileModal extends StatefulWidget {
  final String initialUsername;
  final String initialStatusWhisper;
  final String? avatarUrl;
  final VoidCallback onPhotoTap;

  const EditProfileModal({
    super.key,
    required this.initialUsername,
    required this.initialStatusWhisper,
    this.avatarUrl,
    required this.onPhotoTap,
  });

  static void show(
    BuildContext context, {
    required String initialUsername,
    required String initialStatusWhisper,
    String? avatarUrl,
    required VoidCallback onPhotoTap,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditProfileModal(
        initialUsername: initialUsername,
        initialStatusWhisper: initialStatusWhisper,
        avatarUrl: avatarUrl,
        onPhotoTap: onPhotoTap,
      ),
    );
  }

  @override
  State<EditProfileModal> createState() => _EditProfileModalState();
}

class _EditProfileModalState extends State<EditProfileModal> {
  late final TextEditingController _usernameController;
  late final TextEditingController _whisperController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: widget.initialUsername);
    _whisperController = TextEditingController(text: widget.initialStatusWhisper);
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _whisperController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    final newUsername = _usernameController.text.trim();
    final newWhisper = _whisperController.text.trim();

    if (newUsername.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Username cannot be empty.'),
          backgroundColor: VeilColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    if (newUsername != widget.initialUsername) {
      context.read<AuthBloc>().add(AuthUsernameUpdated(newUsername));
    }

    if (newWhisper != widget.initialStatusWhisper) {
      context.read<HereBloc>().add(HereStatusWhisperUpdated(newWhisper));
    } else if (newUsername != widget.initialUsername) {
      context.read<HereBloc>().add(const HereMyPostsLoadRequested());
    }

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile updated successfully'),
        backgroundColor: VeilColors.purple,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: VeilColors.purple, width: 1.5),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: VeilColors.surfaceBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Row(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Color(0xFF9F67FF), Color(0xFF7C3AED), Color(0xFF5B21B6)],
                  ).createShader(bounds),
                  child: Text(
                    'Edit Profile',
                    style: VeilTypography.headlineSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: VeilColors.textSecondary),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Profile Photo & Badge
            Center(
              child: GestureDetector(
                onTap: widget.onPhotoTap,
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    BlocBuilder<HereBloc, HereState>(
                      builder: (context, state) {
                        String? currentAvatar = widget.avatarUrl;
                        if (state is HereMyPostsLoaded && state.avatarUrl != null) {
                          currentAvatar = state.avatarUrl;
                        }
                        return DailyPulseAvatar(
                          username: widget.initialUsername.isNotEmpty ? widget.initialUsername : '?',
                          avatarUrl: currentAvatar,
                          size: 96,
                          todayCount: 1,
                        );
                      },
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: VeilColors.purple,
                        shape: BoxShape.circle,
                        border: Border.all(color: VeilColors.surface, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: VeilColors.purple.withValues(alpha: 0.5),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 12),
            Center(
              child: Text(
                '@${widget.initialUsername}',
                style: VeilTypography.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Tap photo to change avatar',
                style: VeilTypography.bodySmall.copyWith(color: VeilColors.textSecondary),
              ),
            ),
            const SizedBox(height: 28),

            // Username field
            Text(
              'USERNAME',
              style: VeilTypography.labelSmall.copyWith(
                color: VeilColors.textSecondary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _usernameController,
              style: VeilTypography.bodyLarge.copyWith(color: VeilColors.textPrimary),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.alternate_email_rounded, color: VeilColors.purpleLight),
                filled: true,
                fillColor: VeilColors.surfaceElevated,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: VeilColors.surfaceBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: VeilColors.surfaceBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: VeilColors.purple),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Status Whisper field
            Text(
              'STATUS WHISPER (24H BIO)',
              style: VeilTypography.labelSmall.copyWith(
                color: VeilColors.textSecondary,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _whisperController,
              style: VeilTypography.bodyLarge.copyWith(color: VeilColors.textPrimary),
              maxLength: 60,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.chat_bubble_outline_rounded, color: VeilColors.purpleLight),
                hintText: 'What is happening today?',
                hintStyle: VeilTypography.bodyMedium.copyWith(color: VeilColors.textMuted),
                filled: true,
                fillColor: VeilColors.surfaceElevated,
                counterStyle: VeilTypography.bodySmall.copyWith(color: VeilColors.textMuted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: VeilColors.surfaceBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: VeilColors.surfaceBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: VeilColors.purple),
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VeilColors.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                  shadowColor: VeilColors.purple.withValues(alpha: 0.4),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(
                        'Save Changes',
                        style: VeilTypography.labelLarge.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
