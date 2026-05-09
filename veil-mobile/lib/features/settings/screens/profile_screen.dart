import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/bloc/auth_bloc.dart';
import '../../auth/bloc/auth_state.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback onBack;

  const ProfileScreen({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: onBack,
        ),
        title: Text('Profile', style: VeilTypography.titleLarge),
      ),
      body: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is AuthAuthenticated) {
            return ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              children: [
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: VeilColors.purpleFaint,
                      border: Border.all(color: VeilColors.purple.withValues(alpha: 0.3), width: 2),
                    ),
                    child: Center(
                      child: Text(
                        state.username.isNotEmpty ? state.username[0].toUpperCase() : '?',
                        style: VeilTypography.titleLarge.copyWith(
                          fontSize: 40,
                          color: VeilColors.purple,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _ProfileItem(label: 'Username', value: state.username),
                const SizedBox(height: 16),
                _ProfileItem(label: 'User ID', value: state.userId),
                const SizedBox(height: 16),
                _ProfileItem(label: 'Public Key', value: state.publicKey),
              ],
            );
          }
          return const Center(child: CircularProgressIndicator(color: VeilColors.purple));
        },
      ),
    );
  }
}

class _ProfileItem extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VeilColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: VeilColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: VeilTypography.labelSmall.copyWith(color: VeilColors.textMuted),
          ),
          const SizedBox(height: 8),
          SelectableText(
            value,
            style: VeilTypography.bodyMedium,
          ),
        ],
      ),
    );
  }
}
