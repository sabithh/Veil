// Veil Add Friend Screen with Pairing Flow

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../pairing/models/qr_payload.dart';
import '../../pairing/screens/qr_scan_screen.dart';
import '../../pairing/screens/qr_show_screen.dart';
import '../bloc/friends_bloc.dart';
import '../repository/friends_repository.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class AddFriendScreen extends StatefulWidget {
  final Function(QrPayload payload) onQrScan;

  const AddFriendScreen({
    super.key, 
    required this.onQrScan,
  });

  @override
  State<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends State<AddFriendScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        title: Text('Add Friend', style: VeilTypography.titleLarge),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // ─── QR Actions ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: const Text('My QR'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const QrShowScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('Scan QR'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(context);
                      final status = await Permission.camera.request();
                      if (!mounted) return;

                      if (!status.isGranted) {
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Camera permission is required to scan QR codes.'),
                          ),
                        );
                        return;
                      }

                      final payload = await navigator.push<QrPayload>(
                        MaterialPageRoute(builder: (_) => const QrScanScreen()),
                      );
                      if (!mounted) return;

                      if (payload != null) {
                        widget.onQrScan(payload);
                      }
                    },
                  ),
                ),
              ],
            ).animate().fadeIn(duration: 400.ms),
          ),

          // ─── Search Bar ──────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            child: TextFormField(
              controller: _searchCtrl,
              style: VeilTypography.bodyLarge,
              decoration: const InputDecoration(
                hintText: 'Search by username',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (q) {
                context.read<FriendsBloc>().add(FriendsSearchRequested(q.trim()));
              },
            ),
          ).animate().fadeIn(duration: 400.ms),

          // ─── Results ─────────────────────────────────────────────────────
          Expanded(
            child: BlocBuilder<FriendsBloc, FriendsState>(
              builder: (context, state) {
                if (state is FriendsSearchResults) {
                  if (state.isLoading) {
                    return const Center(
                        child: CircularProgressIndicator(color: VeilColors.purple));
                  }
                  if (state.results.isEmpty && _searchCtrl.text.isNotEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.person_search_rounded,
                              color: VeilColors.textMuted, size: 48),
                          const SizedBox(height: 16),
                          Text('No users found', style: VeilTypography.bodyMedium),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    itemCount: state.results.length,
                    itemBuilder: (context, i) {
                      final user = state.results[i];
                      return _UserResultTile(
                        username:  user.username,
                        onRequestTap: () => _onRequest(user),
                      ).animate(delay: Duration(milliseconds: i * 60)).fadeIn().slideX(begin: -0.05);
                    },
                  );
                }

                if (state is FriendRequestSentState) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle_outline_rounded,
                            color: VeilColors.signalGreen, size: 56),
                        const SizedBox(height: 16),
                        Text('Request sent to ${state.targetUsername}!',
                            style: VeilTypography.headlineSmall),
                        const SizedBox(height: 8),
                        Text('They\'ll need to accept before pairing.',
                            style: VeilTypography.bodyMedium),
                      ],
                    ).animate().scale(),
                  );
                }

                // Default — show prompt
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.person_search_rounded,
                          color: VeilColors.textMuted, size: 56),
                      const SizedBox(height: 16),
                      Text('Search for a friend by username',
                          style: VeilTypography.bodyMedium),
                    ],
                  ).animate().fadeIn(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _onRequest(FriendSearchResult user) {
    context.read<FriendsBloc>().add(FriendRequestSent(user.username));
  }
}

// ─── User Result Tile ─────────────────────────────────────────────────────────

class _UserResultTile extends StatelessWidget {
  final String username;
  final VoidCallback onRequestTap;
  const _UserResultTile({required this.username, required this.onRequestTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: VeilColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VeilColors.surfaceBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VeilColors.purpleFaint,
                border: Border.all(color: VeilColors.purple.withValues(alpha: 0.3)),
              ),
              child: Center(
                child: Text(
                  username[0].toUpperCase(),
                  style: VeilTypography.titleMedium.copyWith(color: VeilColors.purple),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(username, style: VeilTypography.titleMedium),
            ),
            OutlinedButton(
              onPressed: onRequestTap,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(110, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person_add_alt_1_rounded, size: 14),
                  SizedBox(width: 6),
                  Text('Request'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
