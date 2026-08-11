// Veil Settings Screen — Professional full-featured settings

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/bloc/auth_state.dart';
import '../../auth/repository/auth_repository.dart';
import '../../here/bloc/here_bloc.dart';
import '../../here/bloc/here_event.dart';
import '../../here/screens/here_camera_screen.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/storage/local_db.dart';
import '../widgets/edit_profile_modal.dart';
import 'about_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_screen.dart';

const _kSupportEmail = 'support@veil.app';
const _kPushNotifPrefKey = 'push_notifications_enabled';

class SettingsScreen extends StatefulWidget {
  final VoidCallback onBack;
  const SettingsScreen({super.key, required this.onBack});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _pushEnabled = true;
  PackageInfo? _packageInfo;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _pushEnabled = prefs.getBool(_kPushNotifPrefKey) ?? true;
        _packageInfo = info;
      });
    }
  }

  Future<void> _togglePush(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPushNotifPrefKey, value);
    if (mounted) setState(() => _pushEnabled = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      body: SafeArea(
        child: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, authState) {
            final username = authState is AuthAuthenticated ? authState.username : '';
            final email = authState is AuthAuthenticated
                ? (serviceLocator<AuthRepository>().getCurrentUserEmail() ?? '')
                : '';

            return CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // ─── App Bar ──────────────────────────────────────────────
                SliverAppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  pinned: true,
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    onPressed: widget.onBack,
                  ),
                  title: ShaderMask(
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFF9F67FF), Color(0xFF7C3AED), Color(0xFF5B21B6)],
                    ).createShader(bounds),
                    child: Text(
                      'Settings',
                      style: VeilTypography.titleLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  centerTitle: true,
                ),

                // ─── Body ─────────────────────────────────────────────────
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // ── Profile Header Card ──────────────────────────────
                      _buildProfileHeader(username, email),
                      const SizedBox(height: 28),

                      // ── Account ──────────────────────────────────────────
                      const _SectionLabel('Account'),
                      _SettingCard(children: [
                        _SettingRow(
                          icon: Icons.lock_reset_rounded,
                          iconColor: VeilColors.purple,
                          label: 'Change Password',
                          onTap: () => _showChangePassword(context),
                        ),
                      ]),

                      const SizedBox(height: 28),

                      // ── Notifications ────────────────────────────────────
                      const _SectionLabel('Notifications'),
                      const SizedBox(height: 10),
                      _SettingCard(children: [
                        _SettingToggleRow(
                          icon: Icons.notifications_outlined,
                          iconColor: VeilColors.signalGreen,
                          label: 'Push Notifications',
                          value: _pushEnabled,
                          onChanged: _togglePush,
                        ),
                        const _SettingReadOnlyRow(
                          icon: Icons.vibration_rounded,
                          iconColor: VeilColors.signalGreen,
                          label: 'Sound & Vibration',
                          value: 'Always on',
                        ),
                      ]),



                      const SizedBox(height: 28),

                      // ── Security ─────────────────────────────────────────
                      const _SectionLabel('Security'),
                      const SizedBox(height: 10),
                      const _SettingCard(children: [
                        _SettingReadOnlyRow(
                          icon: Icons.shield_outlined,
                          iconColor: VeilColors.signalGreen,
                          label: 'End-to-End Encryption',
                          value: 'Always on',
                          valueBadge: true,
                        ),
                        _SettingReadOnlyRow(
                          icon: Icons.verified_user_outlined,
                          iconColor: VeilColors.signalGreen,
                          label: 'Message Authentication',
                          value: 'Always on',
                          valueBadge: true,
                        ),
                      ]),

                      const SizedBox(height: 28),

                      // ── Privacy ──────────────────────────────────────────
                      const _SectionLabel('Privacy'),
                      const SizedBox(height: 10),
                      _SettingCard(children: [
                        const _SettingReadOnlyRow(
                          icon: Icons.cloud_off_rounded,
                          iconColor: VeilColors.signalGreen,
                          label: 'Zero Server Storage',
                          value: 'Active',
                          valueBadge: true,
                        ),
                        _SettingRow(
                          icon: Icons.delete_sweep_outlined,
                          iconColor: VeilColors.warning,
                          label: 'Clear Local Data',
                          onTap: () => _confirmClearLocalData(context),
                        ),
                        _SettingRow(
                          icon: Icons.policy_outlined,
                          iconColor: VeilColors.purple,
                          label: 'Privacy Policy',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (ctx) => PrivacyPolicyScreen(onBack: () => Navigator.pop(ctx)),
                            ),
                          ),
                        ),
                        _SettingRow(
                          icon: Icons.gavel_rounded,
                          iconColor: VeilColors.purple,
                          label: 'Terms of Service',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (ctx) => TermsScreen(onBack: () => Navigator.pop(ctx)),
                            ),
                          ),
                        ),
                      ]),

                      const SizedBox(height: 28),

                      // ── Support & About ──────────────────────────────────
                      const _SectionLabel('Support & About'),
                      const SizedBox(height: 10),
                      _SettingCard(children: [
                        _SettingRow(
                          icon: Icons.info_outline_rounded,
                          iconColor: VeilColors.purple,
                          label: 'About Veil',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (ctx) => AboutScreen(onBack: () => Navigator.pop(ctx)),
                            ),
                          ),
                        ),
                        _SettingRow(
                          icon: Icons.mail_outline_rounded,
                          iconColor: VeilColors.purple,
                          label: 'Contact Support',
                          onTap: () => _launchUrl('mailto:$_kSupportEmail?subject=Veil Support'),
                        ),
                        _SettingReadOnlyRow(
                          icon: Icons.smartphone_rounded,
                          iconColor: VeilColors.textMuted,
                          label: 'App Version',
                          value: _packageInfo != null
                              ? 'v${_packageInfo!.version} (${_packageInfo!.buildNumber})'
                              : '—',
                        ),
                      ]),

                      const SizedBox(height: 36),

                      // ── Danger Zone ──────────────────────────────────────
                      const _SectionLabel('Danger Zone'),
                      const SizedBox(height: 10),
                      _DangerCard(children: [
                        _SettingRow(
                          icon: Icons.logout_rounded,
                          iconColor: VeilColors.danger,
                          label: 'Sign Out',
                          labelColor: VeilColors.danger,
                          onTap: () => _signOut(context),
                        ),
                        _SettingRow(
                          icon: Icons.delete_forever_rounded,
                          iconColor: VeilColors.danger,
                          label: 'Delete Account',
                          labelColor: VeilColors.danger,
                          onTap: () => _confirmDeleteAccount(context),
                        ),
                      ]),

                      const SizedBox(height: 24),

                      // ── Version Footer ───────────────────────────────────
                      Center(
                        child: Text(
                          'Built for privacy. Designed for resilience.',
                          style: VeilTypography.bodySmall.copyWith(
                            color: VeilColors.textMuted,
                            fontSize: 11,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      const SizedBox(height: 60),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ─── Profile Header ─────────────────────────────────────────────────────────

  Widget _buildProfileHeader(String username, String email) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            VeilColors.purple.withValues(alpha: 0.15),
            VeilColors.purpleDark.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VeilColors.purple.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: VeilColors.purpleGradient,
              boxShadow: [
                BoxShadow(
                  color: VeilColors.purple.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                username.isNotEmpty ? username[0].toUpperCase() : '?',
                style: VeilTypography.titleLarge.copyWith(
                  fontSize: 24,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Name & Email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '@$username',
                  style: VeilTypography.titleMedium.copyWith(
                    color: VeilColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: VeilTypography.bodySmall.copyWith(
                      color: VeilColors.textSecondary,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // Edit chevron
          GestureDetector(
            onTap: () => _openEditProfile(context, username),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: VeilColors.purple.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.edit_outlined,
                color: VeilColors.purpleLight,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0);
  }

  // ─── Edit Profile ───────────────────────────────────────────────────────────

  void _openEditProfile(BuildContext context, String username) {
    EditProfileModal.show(
      context,
      initialUsername: username,
      initialStatusWhisper: '',
      onPhotoTap: () {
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
      },
    );
  }

  // ─── Dialogs ────────────────────────────────────────────────────────────────

  void _confirmDeleteAccount(BuildContext context) {
    final ctrl = TextEditingController();
    final authState = context.read<AuthBloc>().state;
    final username = authState is AuthAuthenticated ? authState.username : '';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final confirmed = ctrl.text.trim() == username;
          return AlertDialog(
            backgroundColor: VeilColors.surfaceElevated,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: VeilColors.surfaceBorder),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: VeilColors.dangerFaint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.delete_forever_rounded, color: VeilColors.danger, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text('Delete Account', style: VeilTypography.titleLarge)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This is permanent. Your account, profile, and all cryptographic keys will be deleted. You will lose access to all existing conversations.',
                  style: VeilTypography.bodyMedium,
                ),
                const SizedBox(height: 20),
                Text(
                  'Type your username ($username) to confirm',
                  style: VeilTypography.labelMedium.copyWith(color: VeilColors.textPrimary),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  style: VeilTypography.bodyLarge,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: username,
                    hintStyle: VeilTypography.bodyLarge.copyWith(color: VeilColors.textMuted),
                    filled: true,
                    fillColor: VeilColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                style: TextButton.styleFrom(foregroundColor: VeilColors.textSecondary),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: confirmed
                    ? () {
                        Navigator.pop(ctx);
                        context.read<AuthBloc>().add(const AuthDeleteAccountRequested());
                      }
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: VeilColors.danger,
                  disabledBackgroundColor: VeilColors.dangerFaint,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text('Delete permanently'),
              ),
            ],
          );
        },
      ),
    );
  }


  void _showChangePassword(BuildContext context) {
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: VeilColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: VeilColors.surfaceBorder),
          ),
          title: Text('Change Password', style: VeilTypography.titleLarge),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: VeilColors.purpleFaint,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: VeilColors.purple.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.password_rounded, color: VeilColors.purple, size: 24),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        "We'll send a 6-digit OTP to your registered email.",
                        style: VeilTypography.bodyMedium.copyWith(color: VeilColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              style: TextButton.styleFrom(foregroundColor: VeilColors.textSecondary),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: loading
                  ? null
                  : () async {
                      setState(() => loading = true);
                        try {
                          final email = serviceLocator<AuthRepository>()
                              .getCurrentUserEmail();
                          if (email == null || email.isEmpty) {
                            throw Exception('No email address found for this account.');
                          }
                          
                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            context.read<AuthBloc>().add(AuthForgotPasswordRequested(email: email));
                          }
                      } catch (e) {
                        setState(() => loading = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.toString().replaceFirst('Exception: ', '')),
                              backgroundColor: VeilColors.danger,
                            ),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: VeilColors.purple,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: loading
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Send OTP'),
            ),
          ],
        ),
      ),
    );
  }



  void _confirmClearLocalData(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: VeilColors.surfaceBorder),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: VeilColors.warningFaint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_sweep_outlined, color: VeilColors.warning, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text('Clear Local Data', style: VeilTypography.titleLarge)),
          ],
        ),
        content: Text(
          'This will clear cached friend data and local chat history from this device. Your account, encryption keys, and server-side data will remain intact.\n\nYou may need to re-pair with friends after clearing.',
          style: VeilTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(foregroundColor: VeilColors.textSecondary),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final db = serviceLocator<VeilLocalDatabase>();
                await db.clearAllFriends();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Local data cleared successfully'),
                      backgroundColor: VeilColors.signalGreenDim,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to clear data: ${e.toString().replaceFirst("Exception: ", "")}'),
                      backgroundColor: VeilColors.danger,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: VeilColors.warning,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Clear Data'),
          ),
        ],
      ),
    );
  }

  void _signOut(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (context) => AlertDialog(
        backgroundColor: VeilColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: VeilColors.surfaceBorder),
        ),
        title: Text('Sign Out', style: VeilTypography.titleLarge),
        content: Text('Are you sure you want to sign out?', style: VeilTypography.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: VeilColors.textSecondary),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              ctx.read<AuthBloc>().add(const AuthLogoutRequested());
            },
            style: FilledButton.styleFrom(
              backgroundColor: VeilColors.danger,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        label.toUpperCase(),
        style: VeilTypography.labelMedium.copyWith(
          color: VeilColors.purpleLight,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingCard({required this.children});
  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VeilColors.surfaceBorder.withValues(alpha: 0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children.asMap().entries.map((e) {
          return Column(
            children: [
              e.value,
              if (e.key < children.length - 1)
                Divider(height: 1, thickness: 1, color: VeilColors.surfaceBorder.withValues(alpha: 0.5), indent: 56),
            ],
          );
        }).toList(),
      ),
    ).animate().fadeIn(duration: 400.ms, curve: Curves.easeOut).slideY(begin: 0.1, end: 0);
  }
}

class _DangerCard extends StatelessWidget {
  final List<Widget> children;
  const _DangerCard({required this.children});
  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: VeilColors.danger.withValues(alpha: 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: VeilColors.danger.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: children.asMap().entries.map((e) {
          return Column(
            children: [
              e.value,
              if (e.key < children.length - 1)
                Divider(height: 1, thickness: 1, color: VeilColors.danger.withValues(alpha: 0.15), indent: 56),
            ],
          );
        }).toList(),
      ),
    ).animate(delay: 200.ms).fadeIn(duration: 400.ms, curve: Curves.easeOut).slideY(begin: 0.1, end: 0);
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final Color? labelColor;
  final VoidCallback onTap;

  const _SettingRow({
    required this.icon,
    this.iconColor = VeilColors.textSecondary,
    required this.label,
    this.labelColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        highlightColor: VeilColors.purpleFaint,
        splashColor: VeilColors.purpleFaint.withValues(alpha: 0.1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: VeilTypography.bodyLarge.copyWith(
                    color: labelColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: VeilColors.surfaceBorder, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingReadOnlyRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? value;
  final bool valueBadge;

  const _SettingReadOnlyRow({
    required this.icon,
    this.iconColor = VeilColors.textSecondary,
    required this.label,
    this.value,
    this.valueBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: VeilTypography.bodyLarge)),
          if (value != null)
            valueBadge
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: VeilColors.signalGreenFaint,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      value!,
                      style: VeilTypography.labelSmall.copyWith(
                        color: VeilColors.signalGreen,
                        fontWeight: FontWeight.w600,
                        fontSize: 10,
                      ),
                    ),
                  )
                : Text(value!, style: VeilTypography.bodyMedium.copyWith(color: VeilColors.textMuted)),
        ],
      ),
    );
  }
}

class _SettingToggleRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingToggleRow({
    required this.icon,
    this.iconColor = VeilColors.textSecondary,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: VeilTypography.bodyLarge)),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: VeilColors.purple,
            activeTrackColor: VeilColors.purple.withValues(alpha: 0.3),
            inactiveThumbColor: VeilColors.textMuted,
            inactiveTrackColor: VeilColors.surfaceElevated,
          ),
        ],
      ),
    );
  }
}
