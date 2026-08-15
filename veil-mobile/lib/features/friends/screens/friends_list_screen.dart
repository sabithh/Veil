// Veil Friends List Screen
// Home screen showing all paired friends with presence status

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/friends_bloc.dart';
import '../repository/friends_repository.dart';
import '../../../core/di/service_locator.dart';
import '../../../core/services/presence_service.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class FriendsListScreen extends StatefulWidget {
  final Function(FriendListItem) onFriendTap;
  final VoidCallback onAddFriend;
  final VoidCallback onSettingsTap;

  const FriendsListScreen({
    super.key,
    required this.onFriendTap,
    required this.onAddFriend,
    required this.onSettingsTap,
  });

  @override
  State<FriendsListScreen> createState() => _FriendsListScreenState();
}

class _FriendsListScreenState extends State<FriendsListScreen> {
  final _searchController = TextEditingController();
  String _filter = '';
  Set<String> _onlineIds = {};
  StreamSubscription<Set<String>>? _presenceSub;

  @override
  void initState() {
    super.initState();
    context.read<FriendsBloc>().add(const FriendsLoadRequested());
    _searchController.addListener(() {
      setState(() => _filter = _searchController.text.trim().toLowerCase());
    });
    if (serviceLocator.isRegistered<PresenceService>()) {
      _presenceSub = serviceLocator<PresenceService>()
          .onlineUserIds
          .listen((ids) => setState(() => _onlineIds = ids));
    }
  }

  @override
  void dispose() {
    _presenceSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(BuildContext context, FriendListItem friend) async {
    final bloc = context.read<FriendsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        title: Text('Remove ${friend.friendUsername}?',
            style: VeilTypography.titleMedium),
        content: Text(
          'You\'ll lose your shared keys and conversation. To reconnect, you both need to pair again.',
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
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed == true) {
      bloc.add(FriendDeleted(pairId: friend.pairId, friendId: friend.friendId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF9F67FF), Color(0xFF7C3AED)],
            ).createShader(bounds),
            child: Text('VEIL', style: VeilTypography.wordmark.copyWith(fontSize: 24, color: Colors.white)),
          ),
        ),
        leadingWidth: 80,
        actions: const [
          SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchController,
              style: VeilTypography.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Search friends...',
                hintStyle: VeilTypography.bodyMedium.copyWith(color: VeilColors.textMuted),
                prefixIcon: const Icon(Icons.search_rounded, color: VeilColors.textMuted, size: 20),
                suffixIcon: _filter.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18, color: VeilColors.textMuted),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: VeilColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                context.read<FriendsBloc>().add(const FriendsLoadRequested());
              },
              color: VeilColors.purple,
              backgroundColor: VeilColors.surface,
              child: BlocBuilder<FriendsBloc, FriendsState>(
                builder: (context, state) {
                  if (state is FriendsLoading || state is FriendsSearchResults) {
                    return const Center(
                      child: CircularProgressIndicator(color: VeilColors.purple),
                    );
                  }

                  if (state is FriendsError) {
                    return _ErrorState(message: state.message,
                        onRetry: () => context.read<FriendsBloc>().add(const FriendsLoadRequested()));
                  }

                  final allFriends = (state is FriendsLoaded) ? state.friends : <FriendListItem>[];
                  final pending = (state is FriendsLoaded) ? state.pendingRequests : <PendingRequest>[];

                  final friends = _filter.isEmpty
                      ? allFriends
                      : allFriends.where((f) =>
                          f.friendUsername.toLowerCase().contains(_filter)).toList();

                  if (allFriends.isEmpty && pending.isEmpty) {
                    return _EmptyState(onAddFriend: widget.onAddFriend);
                  }

                  if (friends.isEmpty && pending.isEmpty) {
                    return Center(
                      child: Text(
                        'No friends match "$_filter"',
                        style: VeilTypography.bodyMedium.copyWith(color: VeilColors.textMuted),
                      ),
                    );
                  }

                  return CustomScrollView(
                    slivers: [
                      // ─── Pending Requests ────────────────────────────────
                      if (pending.isNotEmpty && _filter.isEmpty) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: Text('Pending requests', style: VeilTypography.labelMedium),
                          ),
                        ),
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _PendingRequestTile(
                              request: pending[i],
                              onAccept: () => context.read<FriendsBloc>().add(
                                  FriendRequestAccepted(pending[i].requestId)),
                            ).animate(delay: Duration(milliseconds: i * 80)).fadeIn().slideX(begin: -0.05),
                            childCount: pending.length,
                          ),
                        ),
                        const SliverToBoxAdapter(child: Divider(height: 24)),
                      ],

                      // ─── Friends ─────────────────────────────────────────
                      if (friends.isNotEmpty) SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                          child: Text('Connections', style: VeilTypography.labelMedium),
                        ),
                      ),

                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, i) => _FriendTile(
                            friend: friends[i],
                            isOnline: _onlineIds.contains(friends[i].friendId),
                            onTap: () => widget.onFriendTap(friends[i]),
                            onLongPress: () => _confirmDelete(context, friends[i]),
                          ).animate(delay: Duration(milliseconds: i * 80 + 50)).fadeIn().slideX(begin: -0.05),
                          childCount: friends.length,
                        ),
                      ),

                      const SliverToBoxAdapter(child: SizedBox(height: 100)),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: widget.onAddFriend,
        tooltip: 'Add friend',
        child: const Icon(Icons.person_add_rounded),
      ).animate(delay: 300.ms).scale(begin: const Offset(0, 0)),
    );
  }
}

// ─── Friend Tile ──────────────────────────────────────────────────────────────

class _FriendTile extends StatefulWidget {
  final FriendListItem friend;
  final bool isOnline;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _FriendTile({
    required this.friend,
    required this.isOnline,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<_FriendTile> createState() => _FriendTileState();
}

class _FriendTileState extends State<_FriendTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return InkWell(
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: VeilColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VeilColors.surfaceBorder),
          ),
          child: Row(
            children: [
              _StatusDot(isOnline: widget.isOnline, isRadio: false, pulseCtrl: _pulseCtrl),
              const SizedBox(width: 14),

              // Avatar
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VeilColors.purpleFaint,
                  border: Border.all(color: VeilColors.purple.withValues(alpha: 0.3)),
                ),
                child: Center(
                  child: Text(
                    widget.friend.friendUsername[0].toUpperCase(),
                    style: VeilTypography.titleMedium.copyWith(
                      color: VeilColors.purple,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Name + info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.friend.friendUsername, style: VeilTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      widget.isOnline ? 'Online' : 'Away',
                      style: VeilTypography.bodySmall.copyWith(
                        color: widget.isOnline
                            ? VeilColors.signalGreen
                            : VeilColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              // Signal strength (muted — no active connection at list level)
              const _SignalBars(bars: 0, isRadio: false),

              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: VeilColors.textMuted, size: 20),
                color: VeilColors.surface,
                onSelected: (value) {
                  if (value == 'remove' && widget.onLongPress != null) {
                    widget.onLongPress!();
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'remove',
                    child: Row(
                      children: [
                        const Icon(Icons.person_remove_rounded, color: VeilColors.danger, size: 18),
                        const SizedBox(width: 10),
                        Text('Remove friend',
                            style: VeilTypography.bodyMedium.copyWith(color: VeilColors.danger)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final bool isOnline, isRadio;
  final AnimationController pulseCtrl;
  const _StatusDot({required this.isOnline, required this.isRadio, required this.pulseCtrl});

  @override
  Widget build(BuildContext context) {
    if (isRadio) {
      return AnimatedBuilder(
        animation: pulseCtrl,
        builder: (_, __) => Container(
          width: 10, height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VeilColors.purple,
            boxShadow: [
              BoxShadow(
                color: VeilColors.purple.withValues(alpha: 0.6 * pulseCtrl.value),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      width: 10, height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isOnline ? VeilColors.signalGreen : VeilColors.textMuted,
      ),
    );
  }
}

class _SignalBars extends StatelessWidget {
  final int bars;
  final bool isRadio;
  const _SignalBars({required this.bars, required this.isRadio});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(4, (i) {
        final active = i < bars;
        final color = isRadio ? VeilColors.purple : VeilColors.signalGreen;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Container(
            width: 3,
            height: (4 + i * 3).toDouble(),
            decoration: BoxDecoration(
              color: active ? color : VeilColors.surfaceBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}

// ─── Pending Request Tile ─────────────────────────────────────────────────────

class _PendingRequestTile extends StatelessWidget {
  final PendingRequest request;
  final VoidCallback onAccept;
  const _PendingRequestTile({required this.request, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: VeilColors.purpleFaint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VeilColors.purple.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.person_add_alt_1_rounded, color: VeilColors.purple, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(request.senderUsername, style: VeilTypography.titleMedium),
                  Text('wants to connect with Veil', style: VeilTypography.bodySmall),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: onAccept,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(80, 36),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text('Accept'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final VoidCallback onAddFriend;
  const _EmptyState({required this.onAddFriend});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VeilColors.purpleFaint,
                border: Border.all(color: VeilColors.purple.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.signal_cellular_alt_rounded,
                  color: VeilColors.purple, size: 44),
            ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),

            const SizedBox(height: 24),
            Text('No connections yet', style: VeilTypography.headlineSmall)
            .animate(delay: 200.ms).fadeIn(),

            const SizedBox(height: 8),
            Text(
              'Add a friend to establish your first\nVeil connection.',
              textAlign: TextAlign.center,
              style: VeilTypography.bodyMedium,
            ).animate(delay: 300.ms).fadeIn(),

            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onAddFriend,
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Add Friend'),
            ).animate(delay: 400.ms).fadeIn().slideY(begin: 0.2),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded, color: VeilColors.textMuted, size: 48),
          const SizedBox(height: 16),
          Text(message, style: VeilTypography.bodyMedium),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
