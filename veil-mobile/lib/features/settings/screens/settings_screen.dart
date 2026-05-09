// Veil Settings Screen

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_event.dart';
import '../../auth/repository/auth_repository.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../core/constants/frequencies.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/di/service_locator.dart';

class SettingsScreen extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onProfileTap;
  const SettingsScreen({super.key, required this.onBack, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: onBack,
        ),
        title: Text('Settings', style: VeilTypography.titleLarge),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          // ─── Account Section ─────────────────────────────────────────────
          const _SectionLabel('Account'),
          const SizedBox(height: 8),
          _SettingCard(children: [
            _SettingRow(
              icon: Icons.person_outline_rounded,
              label: 'View Profile',
              value: '',
              onTap: onProfileTap,
            ),
            _SettingRow(
              icon: Icons.edit_outlined,
              label: 'Change Username',
              value: '',
              onTap: () => _showChangeUsername(context),
            ),
            _SettingRow(
              icon: Icons.lock_reset_rounded,
              label: 'Change Password',
              value: '',
              onTap: () => _showChangePassword(context),
            ),
          ]),

          const SizedBox(height: 24),

          // ─── Radio Section ─────────────────────────────────────────────
          const _SectionLabel('Radio'),
          const SizedBox(height: 8),
          _SettingCard(children: [
            _SettingRow(
              icon: Icons.signal_cellular_alt_rounded,
              label: 'Default Primary Frequency',
              value: '${VeilFrequencies.defaultFrequencies.first.toStringAsFixed(1)} MHz',
              onTap: () {},
            ),
            _SettingRow(
              icon: Icons.repeat_rounded,
              label: 'Beacon Interval',
              value: '30 seconds',
              onTap: () {},
            ),
            _SettingRow(
              icon: Icons.alt_route_rounded,
              label: 'Mesh Routing',
              value: 'Enabled',
              onTap: () {},
            ),
          ]),

          const SizedBox(height: 24),

          // ─── Security Section ──────────────────────────────────────────
          const _SectionLabel('Security'),
          const SizedBox(height: 8),
          _SettingCard(children: [
            _SettingRow(
              icon: Icons.lock_rounded,
              label: 'Encryption',
              value: 'AES-256-GCM',
              onTap: () {},
            ),
            _SettingRow(
              icon: Icons.verified_rounded,
              label: 'Signatures',
              value: 'Ed25519',
              onTap: () {},
            ),
            _SettingRow(
              icon: Icons.fingerprint_rounded,
              label: 'Key Fingerprint',
              value: 'View',
              onTap: () => _showFingerprint(context),
            ),
          ]),

          const SizedBox(height: 24),

          // ─── Privacy Section ───────────────────────────────────────────
          const _SectionLabel('Privacy'),
          const SizedBox(height: 8),
          _SettingCard(children: [
            _SettingRow(
              icon: Icons.delete_outline_rounded,
              label: 'Clear Message History',
              value: '',
              onTap: () => _confirmClear(context),
              isDestructive: false,
            ),
            _SettingRow(
              icon: Icons.info_outline_rounded,
              label: 'Zero Server Storage',
              value: 'Active',
              onTap: () {},
            ),
          ]),

          const SizedBox(height: 24),

          // ─── About Section ─────────────────────────────────────────────
          const _SectionLabel('About'),
          const SizedBox(height: 8),
          _SettingCard(children: [
            _SettingRow(
              icon: Icons.apps_rounded,
              label: 'Version',
              value: '1.0.0',
              onTap: () {},
            ),
            _SettingRow(
              icon: Icons.description_outlined,
              label: 'Open Source',
              value: 'GitHub',
              onTap: () {},
            ),
            _SettingRow(
              icon: Icons.code_rounded,
              label: 'Developed by',
              value: 'Barghah',
              onTap: () {},
            ),
          ]),

          const SizedBox(height: 32),

          // ─── Sign Out ──────────────────────────────────────────────────
          OutlinedButton.icon(
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout_rounded, color: VeilColors.danger),
            label: Text('Sign out', style: VeilTypography.labelLarge
                .copyWith(color: VeilColors.danger)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: VeilColors.danger),
              foregroundColor: VeilColors.danger,
            ),
          ).animate(delay: 200.ms).fadeIn(),

          const SizedBox(height: 40),
        ],
      ),
    );
  }

  void _showChangeUsername(BuildContext context) {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: VeilColors.surface,
          title: Text('Change Username', style: VeilTypography.titleLarge),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: ctrl,
              style: VeilTypography.bodyLarge,
              autocorrect: false,
              decoration: const InputDecoration(
                hintText: 'New username',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (v) {
                final val = v?.trim() ?? '';
                if (val.length < 3) return 'At least 3 characters';
                if (!RegExp(r'^[a-zA-Z0-9]+$').hasMatch(val)) {
                  return 'Letters and numbers only';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: loading
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() => loading = true);
                      try {
                        await serviceLocator<AuthRepository>()
                            .changeUsername(ctrl.text.trim());
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          // Refresh bloc state so username updates everywhere.
                          // ignore: use_build_context_synchronously
                          context.read<AuthBloc>().add(const AuthCheckRequested());
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Username updated'),
                              backgroundColor: VeilColors.signalGreenDim,
                            ),
                          );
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
              child: loading
                  ? const SizedBox(
                      width: 16, height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: VeilColors.purple),
                    )
                  : Text('Save', style: TextStyle(color: VeilColors.purple)),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePassword(BuildContext context) {
    bool loading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: VeilColors.surface,
          title: Text('Change Password', style: VeilTypography.titleLarge),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: VeilColors.purpleFaint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: VeilColors.purple.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.email_outlined,
                        color: VeilColors.purple, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "We'll send a secure reset link to your registered email address.",
                        style: VeilTypography.bodySmall
                            .copyWith(color: VeilColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Click the link in the email to set a new password.',
                style: VeilTypography.bodySmall
                    .copyWith(color: VeilColors.textMuted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: loading
                  ? null
                  : () async {
                      setState(() => loading = true);
                      try {
                        final email = await serviceLocator<AuthRepository>()
                            .sendPasswordResetToCurrentUser();
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Reset link sent to $email'),
                              backgroundColor: VeilColors.signalGreenDim,
                            ),
                          );
                        }
                      } catch (e) {
                        setState(() => loading = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e
                                  .toString()
                                  .replaceFirst('Exception: ', '')),
                              backgroundColor: VeilColors.danger,
                            ),
                          );
                        }
                      }
                    },
              child: loading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: VeilColors.purple),
                    )
                  : const Text('Send reset link',
                      style: TextStyle(color: VeilColors.purple)),
            ),
          ],
        ),
      ),
    );
  }

  void _showFingerprint(BuildContext context) {
    final fingerprint = serviceLocator<KeyManager>().getKeyFingerprint();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        title: Text('Key Fingerprint', style: VeilTypography.titleLarge),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Your Ed25519 public key fingerprint:', style: VeilTypography.bodyMedium),
            const SizedBox(height: 12),
            FutureBuilder<String>(
              future: fingerprint,
              builder: (_, snap) {
                final text = snap.hasError
                    ? 'Error loading fingerprint'
                    : (snap.data ?? '···');
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: VeilColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    text,
                    style: VeilTypography.labelSmall.copyWith(
                      fontFamily: 'monospace',
                      color: VeilColors.purple,
                      letterSpacing: 0,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        title: Text('No history to clear', style: VeilTypography.titleLarge),
        content: Text(
          'Veil never stores message history. Messages disappear when you close a conversation or after the vanish timer expires — nothing is written to disk or any server.',
          style: VeilTypography.bodyMedium,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
        ],
      ),
    );
  }

  void _signOut(BuildContext ctx) {
    ctx.read<AuthBloc>().add(const AuthLogoutRequested());
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) {
    return Text(label.toUpperCase(),
        style: VeilTypography.labelSmall.copyWith(letterSpacing: 1.2));
  }
}

class _SettingCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingCard({required this.children});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VeilColors.surfaceBorder),
      ),
      child: Column(
        children: children.asMap().entries.map((e) {
          return Column(
            children: [
              e.value,
              if (e.key < children.length - 1)
                const Divider(height: 1, color: VeilColors.surfaceBorder),
            ],
          );
        }).toList(),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isDestructive;
  const _SettingRow({
    required this.icon, required this.label, required this.value,
    required this.onTap, this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon,
          color: isDestructive ? VeilColors.danger : VeilColors.textMuted,
          size: 20),
      title: Text(label,
          style: VeilTypography.bodyLarge.copyWith(
            color: isDestructive ? VeilColors.danger : VeilColors.textPrimary,
          )),
      trailing: value.isEmpty
          ? const Icon(Icons.chevron_right_rounded, color: VeilColors.textMuted, size: 18)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value, style: VeilTypography.bodySmall.copyWith(
                  color: VeilColors.purple)),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded,
                    color: VeilColors.textMuted, size: 18),
              ],
            ),
      onTap: onTap,
    );
  }
}
