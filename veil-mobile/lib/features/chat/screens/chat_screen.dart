// Veil Chat Screen — the flagship UI
// Dark, minimal, with status band, animated message bubbles, frequency info.

import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:camera/camera.dart';
import '../bloc/chat_bloc.dart';
import '../models/message.dart';
import '../widgets/ghost_photo_bubble.dart';
import '../../pairing/models/friend_config.dart';
import '../../expression/models/expression_model.dart';

import '../../../core/services/notification_service.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';

class ChatScreen extends StatefulWidget {
  final FriendConfig friend;

  const ChatScreen({super.key, required this.friend});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageCtrl   = TextEditingController();
  final _scrollCtrl    = ScrollController();
  final _focusNode     = FocusNode();
  bool _isComposing    = false;
  // Track which message IDs we've already shown a "failed" snackbar for, so
  // we don't keep nagging the user as the state stream emits.
  final Set<String> _surfacedFailedIds = {};
  // Track mic permission state so we only show the snackbar on transition.
  bool? _prevMicPermGranted;
  // Track camera permission state for expression monitoring.
  bool? _prevCameraPermGranted;
  // Ping cooldown — button disabled for 30 s after each tap.
  bool _pingOnCooldown = false;

  @override
  void initState() {
    super.initState();
    context.read<ChatBloc>().add(ChatInitialize(widget.friend));
    // Suppress push notifications while this chat is in the foreground
    NotificationService.currentlyViewingFriendId = widget.friend.friendId;
  }

  @override
  void dispose() {
    if (NotificationService.currentlyViewingFriendId == widget.friend.friendId) {
      NotificationService.currentlyViewingFriendId = null;
    }
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    context.read<ChatBloc>().add(ChatMessageSendRequested(text));
    _messageCtrl.clear();
    setState(() => _isComposing = false);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  Future<void> _sendGhostPhoto() async {
    // Check camera permission
    final status = await Permission.camera.request();
    if (!mounted || !status.isGranted) return;

    final cameras = await availableCameras();
    if (!mounted || cameras.isEmpty) return;

    // Open the camera — controller is initialised inside _GhostCameraPage
    // so the stream does not start until the page is displayed.
    final result = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _GhostCameraPage(cameras: cameras),
      ),
    );

    if (!mounted || result == null) return;
    context.read<ChatBloc>().add(ChatGhostPhotoSendRequested(result));
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (!mounted) return;
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VeilColors.background,
      appBar: _buildAppBar(),
      body: BlocConsumer<ChatBloc, ChatState>(
        listener: (context, state) {
          if (state is ChatReady && state.messages.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
          }
          if (state is ChatReady) {
            for (final m in state.messages) {
              if (m.isMe &&
                  m.status == MessageStatus.failed &&
                  !_surfacedFailedIds.contains(m.id)) {
                _surfacedFailedIds.add(m.id);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Row(children: [
                    Icon(Icons.error_outline_rounded,
                        color: Colors.white, size: 18),
                    SizedBox(width: 10),
                    Expanded(child: Text("Couldn't send. Check your connection and try again.")),
                  ]),
                  backgroundColor: VeilColors.danger,
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 4),
                ));
              }
            }

            // Mic permission denied transition
            if (state.micPermissionGranted == false &&
                _prevMicPermGranted != false) {
              _prevMicPermGranted = false;
              final messenger = ScaffoldMessenger.of(context);
              Permission.microphone.isPermanentlyDenied.then((permanent) {
                if (!mounted) return;
                messenger.showSnackBar(SnackBar(
                  content: Text(permanent
                      ? 'Microphone access is blocked. Enable it in Settings to use voice.'
                      : 'Microphone permission denied.'),
                  backgroundColor: VeilColors.surface,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 4),
                  action: permanent
                      ? const SnackBarAction(
                          label: 'Settings',
                          textColor: VeilColors.purple,
                          onPressed: openAppSettings,
                        )
                      : null,
                ));
              });
            } else if (state.micPermissionGranted == true) {
              _prevMicPermGranted = true;
            }
            
            // Camera permission denied transition (Expression Monitoring)
            if (state.cameraPermissionGranted == false &&
                _prevCameraPermGranted != false) {
              _prevCameraPermGranted = false;
              final messenger = ScaffoldMessenger.of(context);
              Permission.camera.isPermanentlyDenied.then((permanent) {
                if (!mounted) return;
                messenger.showSnackBar(SnackBar(
                  content: Text(permanent
                      ? 'Camera access is blocked. Enable it in Settings to monitor expressions.'
                      : 'Camera permission denied.'),
                  backgroundColor: VeilColors.surface,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 4),
                  action: permanent
                      ? const SnackBarAction(
                          label: 'Settings',
                          textColor: VeilColors.purple,
                          onPressed: openAppSettings,
                        )
                      : null,
                ));
              });
            } else if (state.cameraPermissionGranted == true) {
              _prevCameraPermGranted = true;
            }
          }
        },
        builder: (context, state) {
          if (state is ChatLoading) {
            return const Center(
              child: CircularProgressIndicator(color: VeilColors.purple),
            );
          }

          if (state is ChatReady) {
            final chatView = Column(
              children: [
                // ─── Transport Status Band ────────────────────────────────
                _TransportBand(
                  friendOnline: state.friendOnline,
                ),

                // ─── Message List ─────────────────────────────────────────
                Expanded(
                  child: state.messages.isEmpty
                      ? _EmptyChatState(
                          friendUsername: widget.friend.friendUsername,
                        )
                      : ListView.builder(
                          controller:  _scrollCtrl,
                          padding:     const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount:   state.messages.length,
                          itemBuilder: (context, i) {
                            final msg  = state.messages[i];
                            final prev = i > 0 ? state.messages[i - 1] : null;
                            final showTimestamp = prev == null ||
                                msg.timestamp.difference(prev.timestamp).inMinutes > 10;
                            return _MessageBubble(
                              message:       msg,
                              showTimestamp: showTimestamp,
                              onRetry: msg.isMe && msg.status == MessageStatus.failed
                                  ? () => context.read<ChatBloc>().add(ChatMessageRetryRequested(msg.id))
                                  : null,
                            ).animate(delay: Duration(milliseconds: i > state.messages.length - 5 ? 0 : 0))
                             .fadeIn(duration: 300.ms)
                             .slideY(begin: 0.2, duration: 300.ms);
                          },
                        ),
                ),

                // ─── Friend's Live Typing Preview ─────────────────────────
                // Own BlocBuilder so only this widget rebuilds per keystroke,
                // not the entire message ListView above it.
                BlocBuilder<ChatBloc, ChatState>(
                  buildWhen: (p, c) =>
                      p is ChatReady &&
                      c is ChatReady &&
                      p.friendComposingText != c.friendComposingText,
                  builder: (_, s) {
                    if (s is! ChatReady) return const SizedBox.shrink();
                    final txt = s.friendComposingText;
                    if (txt == null || txt.isEmpty) return const SizedBox.shrink();
                    return _ComposingPreview(text: txt);
                  },
                ),

                // ─── Remote PTT Indicator ("Friend is talking…") ──────────
                const _RemotePttIndicator(),

                // ─── Composer ─────────────────────────────────────────────
                _ComposerBar(
                  controller:   _messageCtrl,
                  focusNode:    _focusNode,
                  isComposing:  _isComposing,
                  onGhostPhoto: _sendGhostPhoto,
                  onChanged:    (v) {
                    setState(() => _isComposing = v.trim().isNotEmpty);
                    context.read<ChatBloc>().add(ChatComposingChanged(v));
                  },
                  onSend:       _sendMessage,
                ),
              ],
            );
            
            return Stack(
              children: [
                chatView,
                if (state.isExpressionMonitoring)
                  const Positioned(
                    left: 16,
                    bottom: 80, // Above the composer bar
                    child: _ExpressionOverlay(),
                  ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  void _sendPing() {
    if (_pingOnCooldown) return;
    context.read<ChatBloc>().add(const ChatPingFriendRequested());
    setState(() => _pingOnCooldown = true);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text('Ping sent to ${widget.friend.friendUsername}!')),
      ]),
      backgroundColor: VeilColors.purple,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ));
    Future.delayed(const Duration(seconds: 30), () {
      if (mounted) setState(() => _pingOnCooldown = false);
    });
  }

  AppBar _buildAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: VeilColors.purpleFaint,
              border: Border.all(color: VeilColors.purple.withAlpha(77)),
            ),
            child: Center(
              child: Text(
                widget.friend.friendUsername[0].toUpperCase(),
                style: VeilTypography.titleMedium.copyWith(color: VeilColors.purple),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.friend.friendUsername,
                        style: VeilTypography.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    BlocBuilder<ChatBloc, ChatState>(
                      buildWhen: (p, c) =>
                          p is ChatReady && c is ChatReady && p.friendExpression != c.friendExpression,
                      builder: (context, state) {
                        if (state is! ChatReady || state.friendExpression == null || state.friendExpression == Expression.none) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(left: 8.0),
                          child: _ExpressionBadge(expression: state.friendExpression!),
                        )
                            .animate(key: ValueKey(state.friendExpression))
                            .fadeIn(duration: 300.ms)
                            .scale(begin: const Offset(0.5, 0.5), duration: 300.ms);
                      },
                    ),
                  ],
                ),
                BlocBuilder<ChatBloc, ChatState>(
                  buildWhen: (p, c) =>
                      p is ChatReady &&
                      c is ChatReady &&
                      (p.friendOnline != c.friendOnline ||
                          p.transport != c.transport),
                  builder: (ctx, state) {
                    if (state is ChatReady) {
                      final friendHere = state.friendOnline;
                      final label = state.friendOnline
                          ? '👀  here now'
                          : '🔒 End-to-end encrypted';
                      final color = state.friendOnline
                          ? VeilColors.signalGreen
                          : VeilColors.textMuted;
                      return AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          label,
                          key: ValueKey(label),
                          style: VeilTypography.bodySmall.copyWith(
                            color: color,
                            fontWeight: friendHere
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        )
                            .animate(key: ValueKey('anim_$label'))
                            .fadeIn(duration: 250.ms)
                            .slideX(begin: 0.05, duration: 250.ms),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Expression monitor toggle
        BlocBuilder<ChatBloc, ChatState>(
          builder: (context, state) {
            if (state is! ChatReady) {
              return const SizedBox.shrink();
            }
            return Tooltip(
              message: state.isExpressionMonitoring
                  ? 'Stop expression monitoring'
                  : 'Monitor my expressions',
              child: IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    state.isExpressionMonitoring
                        ? Icons.face_retouching_natural
                        : Icons.face_outlined,
                    key: ValueKey(state.isExpressionMonitoring),
                    color: state.isExpressionMonitoring
                        ? VeilColors.signalGreen
                        : VeilColors.textMuted,
                  ),
                ),
                onPressed: () => context
                    .read<ChatBloc>()
                    .add(const ChatExpressionToggleRequested()),
              ),
            );
          },
        ),
        // Ping button — visible only when friend is not currently present.
        BlocBuilder<ChatBloc, ChatState>(
          builder: (_, state) {
            if (state is! ChatReady || state.friendOnline) {
              return const SizedBox.shrink();
            }
            return Tooltip(
              message: _pingOnCooldown
                  ? 'Ping sent — wait 30 s to ping again'
                  : 'Ping ${widget.friend.friendUsername}',
              child: IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    _pingOnCooldown
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    key: ValueKey(_pingOnCooldown),
                    color: _pingOnCooldown
                        ? VeilColors.purple
                        : VeilColors.textMuted,
                  ),
                ),
                onPressed: _pingOnCooldown ? null : _sendPing,
              ),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.more_vert_rounded),
          onPressed: () => _showChatOptions(context),
        ),
      ],
    );
  }

  void _showChatOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VeilColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ChatOptionsSheet(
        friend: widget.friend,
        onSecurityInfo: () {
          Navigator.pop(ctx);
          _showSecurityInfo(context);
        },
      ),
    );
  }

  void _showSecurityInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VeilColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.shield_outlined, color: VeilColors.purple, size: 22),
            const SizedBox(width: 10),
            Text('Security Info', style: VeilTypography.titleLarge),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SecurityRow(label: 'Encryption', value: 'AES-256-GCM'),
            const _SecurityRow(label: 'Key exchange', value: 'X25519 ECDH'),
            const _SecurityRow(label: 'Forward secrecy', value: 'Per-session keys'),
            const _SecurityRow(label: 'Server storage', value: 'None'),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VeilColors.purpleFaint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                "Friend's key fingerprint:\n${widget.friend.friendPublicKey.length > 24 ? '${widget.friend.friendPublicKey.substring(0, 24)}…' : widget.friend.friendPublicKey}",
                style: VeilTypography.labelSmall.copyWith(color: VeilColors.purple),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(
              backgroundColor: VeilColors.purple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

}

// ─── Transport Status Band ─────────────────────────────────────────────────────

class _TransportBand extends StatelessWidget {
  final bool friendOnline;
  const _TransportBand({required this.friendOnline});

  @override
  Widget build(BuildContext context) {
    final color   = friendOnline ? VeilColors.signalGreen : VeilColors.surfaceBorder;
    final bgColor = friendOnline ? VeilColors.signalGreenFaint : VeilColors.surface;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 600),
      color: bgColor,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8, height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: friendOnline
                  ? [BoxShadow(color: color.withAlpha(128), blurRadius: 4, spreadRadius: 1)]
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '🌐 Online',
            style: VeilTypography.labelSmall.copyWith(color: color),
          ),
          const Spacer(),
          Text(
            '🔒 E2E Encrypted',
            style: VeilTypography.labelSmall.copyWith(color: VeilColors.textMuted),
          ),
        ],
      ),
    );
  }
}

// ─── Composing Preview (friend's live typing) ─────────────────────────────────

class _ComposingPreview extends StatelessWidget {
  final String text;
  const _ComposingPreview({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72,
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: VeilColors.surface.withAlpha(140),
                borderRadius: const BorderRadius.only(
                  topLeft:     Radius.circular(18),
                  topRight:    Radius.circular(18),
                  bottomLeft:  Radius.circular(4),
                  bottomRight: Radius.circular(18),
                ),
                border: Border.all(
                  color: VeilColors.surfaceBorder.withAlpha(120),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    text,
                    style: VeilTypography.bodyMedium.copyWith(
                      color: VeilColors.textPrimary.withAlpha(200),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'typing…',
                    style: VeilTypography.labelSmall.copyWith(
                      color: VeilColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Message Bubble ────────────────────────────────────────────────────────────

class _MessageBubble extends StatefulWidget {
  final VeilMessage message;
  final bool showTimestamp;
  final VoidCallback? onRetry;
  const _MessageBubble({required this.message, required this.showTimestamp, this.onRetry});

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble> {
  Timer? _fadeTimer;
  bool _fading = false;

  @override
  void initState() {
    super.initState();
    _scheduleFade();
  }

  @override
  void didUpdateWidget(covariant _MessageBubble old) {
    super.didUpdateWidget(old);
    if (old.message.expiresAt != widget.message.expiresAt) {
      _fadeTimer?.cancel();
      _fading = false;
      _scheduleFade();
    }
  }

  void _scheduleFade() {
    final expiresAt = widget.message.expiresAt;
    if (expiresAt == null) return;
    // Begin fading 900 ms before expiry so the 800 ms animation completes
    // just as the bloc removes the bubble from the list.
    final fadeStart = expiresAt.subtract(const Duration(milliseconds: 900));
    final delay = fadeStart.difference(DateTime.now());
    _fadeTimer = Timer(
      delay.isNegative ? Duration.zero : delay,
      () { if (mounted) setState(() => _fading = true); },
    );
  }

  @override
  void dispose() {
    _fadeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final showTimestamp = widget.showTimestamp;
    final isMe = message.isMe;

    // Ghost photo messages get their own specialised bubble
    if (message.isGhostPhoto) {
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 800),
        opacity: _fading ? 0.0 : 1.0,
        child: Column(
          children: [
            if (showTimestamp)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  _formatTimestamp(message.timestamp),
                  style: VeilTypography.labelSmall,
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GhostPhotoBubble(message: message),
            ),
          ],
        ),
      );
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOut,
      opacity: _fading ? 0.0 : 1.0,
      child: Column(
      children: [
        if (showTimestamp)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _formatTimestamp(message.timestamp),
              style: VeilTypography.labelSmall,
            ),
          ),

        Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            child: GestureDetector(
              onTap: widget.onRetry,
              child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? VeilColors.purple : VeilColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(18),
                  topRight:    const Radius.circular(18),
                  bottomLeft:  Radius.circular(isMe ? 18 : 4),
                  bottomRight: Radius.circular(isMe ? 4 : 18),
                ),
                border: isMe
                    ? null
                    : Border.all(color: VeilColors.surfaceBorder),
                boxShadow: isMe
                    ? [BoxShadow(color: VeilColors.purple.withAlpha(51),
                            blurRadius: 8, offset: const Offset(0, 2))]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    message.plaintext,
                    style: VeilTypography.bodyMedium.copyWith(
                      color: isMe ? Colors.white : VeilColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Transport icon
                      Icon(
                        Icons.wifi_rounded,
                        size: 10,
                        color: isMe ? Colors.white54 : VeilColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      // Status ticks (sent messages only)
                      if (isMe) _StatusTick(status: message.status),
                      // Vanish countdown for ephemeral online messages
                      if (message.expiresAt != null) ...[
                        const SizedBox(width: 4),
                        _VanishCountdown(expiresAt: message.expiresAt!, isMe: isMe),
                      ],
                      // Retry hint
                      if (isMe && message.status == MessageStatus.failed) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Tap to retry',
                          style: VeilTypography.labelSmall.copyWith(
                            color: VeilColors.danger,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  ),
  );
  }

  String _formatTimestamp(DateTime ts) {
    final now = DateTime.now();
    if (now.difference(ts).inDays == 0) {
      return DateFormat('HH:mm').format(ts);
    }
    return DateFormat('MMM d, HH:mm').format(ts);
  }
}

class _StatusTick extends StatelessWidget {
  final MessageStatus status;
  const _StatusTick({required this.status});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (status) {
      MessageStatus.sending   => (Icons.access_time_rounded, Colors.white38),
      MessageStatus.sent      => (Icons.check_rounded, Colors.white54),
      MessageStatus.delivered => (Icons.done_all_rounded, Colors.white70),
      MessageStatus.read      => (Icons.done_all_rounded, VeilColors.signalGreen),
      MessageStatus.failed    => (Icons.error_outline_rounded, VeilColors.danger),
    };
    return Icon(icon, size: 12, color: color);
  }
}

// ─── Vanish Countdown ─────────────────────────────────────────────────────────

class _VanishCountdown extends StatefulWidget {
  final DateTime expiresAt;
  final bool     isMe;
  const _VanishCountdown({required this.expiresAt, required this.isMe});

  @override
  State<_VanishCountdown> createState() => _VanishCountdownState();
}

class _VanishCountdownState extends State<_VanishCountdown> {
  late int _seconds;
  Timer?   _tick;

  @override
  void initState() {
    super.initState();
    _seconds = _remaining();
    if (_seconds > 0) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        final s = _remaining();
        if (mounted) setState(() => _seconds = s);
        if (s <= 0) _tick?.cancel();
      });
    }
  }

  int _remaining() {
    final d = widget.expiresAt.difference(DateTime.now());
    return d.isNegative ? 0 : d.inSeconds + 1;
  }

  @override
  void didUpdateWidget(covariant _VanishCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiresAt != widget.expiresAt) {
      _tick?.cancel();
      _seconds = _remaining();
      if (_seconds > 0) {
        _tick = Timer.periodic(const Duration(seconds: 1), (_) {
          final s = _remaining();
          if (mounted) setState(() => _seconds = s);
          if (s <= 0) _tick?.cancel();
        });
      }
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_seconds <= 0) return const SizedBox.shrink();
    final color = widget.isMe ? Colors.white38 : VeilColors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.timer_outlined, size: 10, color: color),
        const SizedBox(width: 2),
        Text(
          '${_seconds}s',
          style: VeilTypography.labelSmall.copyWith(color: color, fontSize: 9),
        ),
      ],
    );
  }
}

// ─── Composer Bar ─────────────────────────────────────────────────────────────

class _ComposerBar extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isComposing;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onGhostPhoto;
  const _ComposerBar({
    required this.controller, required this.focusNode, required this.isComposing,
    required this.onChanged, required this.onSend, required this.onGhostPhoto,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
      color: VeilColors.background,
      padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 8),
      child: Row(
        children: [
          // PTT mic button — always on the left
          const _PttButton(),

          const SizedBox(width: 8),

          // Input field
          Expanded(
            child: TextField(
              controller:      controller,
              focusNode:       focusNode,
              style:           VeilTypography.bodyMedium,
              onChanged:       onChanged,
              onSubmitted:     (_) => onSend(),
              textInputAction: TextInputAction.send,
              maxLines:        6,
              minLines:        1,
              decoration: InputDecoration(
                hintText: 'Transmit message...',
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled:     true,
                fillColor:  VeilColors.surface,
              ),
            ),
          ),

          // Ghost photo button
          if (!isComposing) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onGhostPhoto,
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: VeilColors.purple.withValues(alpha: 0.4),
                      blurRadius: 8, spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  size: 20, color: Colors.white,
                ),
              ),
            ),
          ],

          // Send button — appears on the right only while composing
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: isComposing
                ? Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: AnimatedContainer(
                      key: const ValueKey('send'),
                      duration: const Duration(milliseconds: 200),
                      width: 48, height: 48,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: VeilColors.purple,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.send_rounded,
                            size: 20, color: Colors.white),
                        onPressed: onSend,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    ),
    );
  }
}

// ─── Empty Chat State ─────────────────────────────────────────────────────────

class _EmptyChatState extends StatelessWidget {
  final String friendUsername;
  const _EmptyChatState({required this.friendUsername});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: VeilColors.purpleFaint,
            ),
            child: const Icon(Icons.lock_outlined,
                color: VeilColors.purple, size: 38),
          ).animate().scale(curve: Curves.elasticOut, duration: 600.ms),
          const SizedBox(height: 20),
          Text('Veil is ready', style: VeilTypography.headlineSmall)
          .animate(delay: 200.ms).fadeIn(),
          const SizedBox(height: 8),
          Text(
            'Send your first encrypted message to $friendUsername.',
            textAlign: TextAlign.center,
            style: VeilTypography.bodyMedium,
          ).animate(delay: 300.ms).fadeIn(),
        ],
      ),
    );
  }
}

// ─── Chat Options Sheet ───────────────────────────────────────────────────────

class _ChatOptionsSheet extends StatelessWidget {
  final FriendConfig friend;
  final VoidCallback onSecurityInfo;
  const _ChatOptionsSheet({
    required this.friend,
    required this.onSecurityInfo,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: VeilColors.surfaceBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(friend.friendUsername, style: VeilTypography.headlineSmall),
          const SizedBox(height: 24),
          _OptionTile(
            icon: Icons.shield_outlined,
            label: 'Security Info',
            sub: 'AES-256-GCM + Ed25519',
            onTap: onSecurityInfo,
          ),
        ],
      ),
    );
  }
}

class _SecurityRow extends StatelessWidget {
  final String label;
  final String value;
  const _SecurityRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: VeilTypography.bodyMedium.copyWith(color: VeilColors.textMuted)),
          ),
          Text(value, style: VeilTypography.bodyMedium),
        ],
      ),
    );
  }
}



class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;
  const _OptionTile({required this.icon, required this.label, required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: VeilColors.purpleFaint,
              ),
              child: Icon(icon, color: VeilColors.purple, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: VeilTypography.titleMedium),
                  Text(sub, style: VeilTypography.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Remote PTT Indicator ─────────────────────────────────────────────────────

class _RemotePttIndicator extends StatelessWidget {
  const _RemotePttIndicator();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (p, c) =>
          p is ChatReady &&
          c is ChatReady &&
          p.remoteTalking != c.remoteTalking,
      builder: (_, state) {
        if (state is! ChatReady || !state.remoteTalking) {
          return const SizedBox.shrink();
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          color: VeilColors.surface,
          child: Row(
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: VeilColors.signalGreenFaint,
                  border: Border.all(
                      color: VeilColors.signalGreen.withAlpha(80)),
                ),
                child: const Icon(Icons.mic_rounded,
                    color: VeilColors.signalGreen, size: 16),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(
                      begin: 0.88,
                      end: 1.0,
                      duration: 800.ms,
                      curve: Curves.easeInOut),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Friend is talking…',
                      style: VeilTypography.bodyMedium
                          .copyWith(color: VeilColors.signalGreen)),
                  Text('Hold mic to talk when they\'re done',
                      style: VeilTypography.labelSmall),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── PTT (Push-to-Talk) Button ────────────────────────────────────────────────

class _PttButton extends StatefulWidget {
  const _PttButton();

  @override
  State<_PttButton> createState() => _PttButtonState();
}

class _PttButtonState extends State<_PttButton>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _scale;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _scale = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 1.14).animate(
      CurvedAnimation(parent: _scale, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scale.dispose();
    super.dispose();
  }

  Widget _ring(double phase, double vu) {
    final radius = 24.0 + vu * 14 + phase * 18;
    final alpha = ((1.0 - phase) * 140).round().clamp(0, 255);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.red.withAlpha(alpha),
          width: 1.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatBloc, ChatState>(
      listenWhen: (p, c) =>
          p is ChatReady &&
          c is ChatReady &&
          p.isTransmitting != c.isTransmitting,
      listener: (_, state) {
        if (state is! ChatReady) return;
        if (state.isTransmitting) {
          _pulse.repeat();
          _scale.forward();
        } else {
          _pulse.stop();
          _pulse.reset();
          _scale.reverse();
        }
      },
      buildWhen: (p, c) =>
          p is ChatReady &&
          c is ChatReady &&
          (p.isTransmitting != c.isTransmitting ||
              p.remoteTalking != c.remoteTalking ||
              p.localVuLevel != c.localVuLevel),
      builder: (ctx, state) {
        if (state is! ChatReady) return const SizedBox(width: 56, height: 56);
        final transmitting = state.isTransmitting;
        final disabled = state.remoteTalking;
        final vu = state.localVuLevel;

        return GestureDetector(
          onTapDown: (disabled || transmitting)
              ? null
              : (_) => ctx.read<ChatBloc>().add(const ChatVoicePressDown()),
          onTapUp: transmitting
              ? (_) => ctx.read<ChatBloc>().add(const ChatVoicePressUp())
              : null,
          onTapCancel: transmitting
              ? () => ctx.read<ChatBloc>().add(const ChatVoicePressUp())
              : null,
          child: AnimatedBuilder(
            animation: Listenable.merge([_pulse, _scaleAnim]),
            builder: (_, __) {
              return Transform.scale(
                scale: _scaleAnim.value,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Dual ripple rings — offset by half-phase for sonar effect
                      if (transmitting) ...[
                        _ring(_pulse.value, vu),
                        _ring((_pulse.value + 0.5) % 1.0, vu),
                      ],
                      // Core button
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: transmitting
                              ? Colors.red
                              : disabled
                                  ? VeilColors.surface.withAlpha(120)
                                  : VeilColors.surface,
                          border: Border.all(
                            color: transmitting
                                ? Colors.red.withAlpha(180)
                                : disabled
                                    ? VeilColors.surfaceBorder.withAlpha(80)
                                    : VeilColors.surfaceBorder,
                            width: transmitting ? 1.5 : 1,
                          ),
                          boxShadow: transmitting
                              ? [
                                  BoxShadow(
                                    color: Colors.red.withAlpha(100),
                                    blurRadius: 12,
                                    spreadRadius: 3,
                                  )
                                ]
                              : null,
                        ),
                        child: Icon(
                          transmitting
                              ? Icons.mic_rounded
                              : disabled
                                  ? Icons.mic_off_rounded
                                  : Icons.mic_none_rounded,
                          size: 22,
                          color: disabled
                              ? VeilColors.textMuted.withAlpha(80)
                              : transmitting
                                  ? Colors.white
                                  : VeilColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ─── Expression UI ─────────────────────────────────────────────────────────

/// A floating animated emoji badge showing the friend's expression.
class _ExpressionBadge extends StatelessWidget {
  final Expression expression;

  const _ExpressionBadge({required this.expression});

  @override
  Widget build(BuildContext context) {
    // Determine glow color based on sentiment
    final glowColor = switch (expression) {
      Expression.smiling || Expression.laughing => VeilColors.signalGreen,
      Expression.angry => VeilColors.danger,
      Expression.sad => VeilColors.purple,
      Expression.surprised => Colors.orangeAccent,
      _ => VeilColors.surface,
    };

    return Tooltip(
      message: '${expression.label} (live)',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: VeilColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: glowColor.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: glowColor.withValues(alpha: 0.2),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Text(
          expression.emoji,
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
  }
}

/// A small circular camera preview overlay showing the local user's feed.
/// Tapping it toggles its visibility (collapses to an icon).
class _ExpressionOverlay extends StatefulWidget {
  const _ExpressionOverlay();

  @override
  State<_ExpressionOverlay> createState() => _ExpressionOverlayState();
}

class _ExpressionOverlayState extends State<_ExpressionOverlay> {
  bool _isMinimized = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ChatBloc, ChatState>(
      buildWhen: (p, c) =>
          p is ChatReady &&
          c is ChatReady &&
          (p.localExpression != c.localExpression ||
              p.isExpressionMonitoring != c.isExpressionMonitoring),
      builder: (context, state) {
        if (state is! ChatReady || !state.isExpressionMonitoring) {
          return const SizedBox.shrink();
        }

        final cameraCtrl = context.read<ChatBloc>().expressionBloc.cameraController;
        final hasCamera = cameraCtrl != null && cameraCtrl.value.isInitialized;

        return GestureDetector(
          onTap: () => setState(() => _isMinimized = !_isMinimized),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutQuart,
            width: _isMinimized ? 40 : 64,
            height: _isMinimized ? 40 : 80,
            decoration: BoxDecoration(
              color: VeilColors.surface,
              borderRadius: BorderRadius.circular(_isMinimized ? 20 : 32),
              border: Border.all(
                color: (state.localExpression == Expression.none || state.localExpression == null)
                    ? VeilColors.textMuted.withValues(alpha: 0.3)
                    : VeilColors.signalGreen.withValues(alpha: 0.6),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasCamera && !_isMinimized)
                  Transform.scale(
                    scale: 1.5, // Zoom slightly to fill rounded rect
                    child: Center(
                      child: CameraPreview(cameraCtrl),
                    ),
                  )
                else if (!_isMinimized)
                  const Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: VeilColors.purple,
                      ),
                    ),
                  ),
                  
                // Minimized state icon
                if (_isMinimized)
                  Center(
                    child: Text(
                      state.localExpression?.emoji ?? '😐',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),

                // Overlay the detected emoji on the camera feed when expanded
                if (!_isMinimized && state.localExpression != null && state.localExpression != Expression.none)
                  Positioned(
                    bottom: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        state.localExpression!.emoji,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─── Ghost Camera Page ─────────────────────────────────────────────────────────
// Minimal fullscreen camera for capturing ghost photos.
// Returns Uint8List (JPEG bytes) to the caller, or null if cancelled.

class _GhostCameraPage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const _GhostCameraPage({required this.cameras});

  @override
  State<_GhostCameraPage> createState() => _GhostCameraPageState();
}

class _GhostCameraPageState extends State<_GhostCameraPage> {
  CameraController? _controller;
  bool _capturing = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (widget.cameras.isEmpty) return;
    _controller = CameraController(
      widget.cameras.first,
      ResolutionPreset.high,
      enableAudio: false,
    );
    try {
      await _controller!.initialize();
      if (mounted) setState(() => _initialized = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    if (_capturing || _controller == null || !_controller!.value.isInitialized) return;
    setState(() => _capturing = true);
    try {
      final file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) Navigator.of(context).pop(bytes);
    } catch (e) {
      if (mounted) Navigator.of(context).pop(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview
          if (_initialized && _controller != null)
            CameraPreview(_controller!)
          else
            const Center(child: CircularProgressIndicator(color: VeilColors.purple)),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(null),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.local_fire_department_rounded,
                              color: Colors.orange, size: 14),
                          SizedBox(width: 4),
                          Text('Ghost Photo',
                              style: TextStyle(color: Colors.white, fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Capture button
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _capture,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: _capturing ? 64 : 72,
                  height: _capturing ? 64 : 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.5),
                        blurRadius: 16, spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: _capturing
                      ? const Center(
                          child: SizedBox(
                            width: 24, height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.local_fire_department_rounded,
                          color: Colors.white, size: 28,
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
