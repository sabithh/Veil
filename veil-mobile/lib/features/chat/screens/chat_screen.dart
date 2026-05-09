// Veil Chat Screen — the flagship UI
// Dark, minimal, with status band, animated message bubbles, frequency info.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../bloc/chat_bloc.dart';
import '../models/message.dart';
import '../../pairing/models/friend_config.dart';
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

  void _scrollToBottom() {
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
          }
        },
        builder: (context, state) {
          if (state is ChatLoading) {
            return const Center(
              child: CircularProgressIndicator(color: VeilColors.purple),
            );
          }

          if (state is ChatReady) {
            return Column(
              children: [
                // ─── Transport Status Band ────────────────────────────────
                _TransportBand(
                  transport:    state.transport,
                  friendOnline: state.friendOnline,
                  frequency:    state.activeFrequency,
                  signalDbm:    state.signalStrength,
                ),

                // ─── Message List ─────────────────────────────────────────
                Expanded(
                  child: state.messages.isEmpty
                      ? _EmptyChatState(friendUsername: widget.friend.friendUsername)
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

                // ─── Composer ─────────────────────────────────────────────
                _ComposerBar(
                  controller:   _messageCtrl,
                  focusNode:    _focusNode,
                  isComposing:  _isComposing,
                  onChanged:    (v) {
                    setState(() => _isComposing = v.trim().isNotEmpty);
                    context.read<ChatBloc>().add(ChatComposingChanged(v));
                  },
                  onSend:       _sendMessage,
                  onHop:        () => context.read<ChatBloc>().add(const ChatFrequencyHopRequested()),
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.friend.friendUsername, style: VeilTypography.titleMedium),
              BlocBuilder<ChatBloc, ChatState>(
                builder: (ctx, state) {
                  if (state is ChatReady) {
                    final (label, color) = switch (state.transport) {
                      MessageTransport.online => state.friendOnline
                          ? ('● Online', VeilColors.signalGreen)
                          : ('🔒 End-to-end encrypted', VeilColors.textMuted),
                      MessageTransport.radio => state.friendOnline
                          ? ('On radio', VeilColors.purple)
                          : ('Listening…', VeilColors.textMuted),
                    };
                    return Text(
                      label,
                      style: VeilTypography.bodySmall.copyWith(color: color),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert_rounded),
          onPressed: () => _showChatOptions(context),
        ),
      ],
    );
  }

  void _showChatOptions(BuildContext context) {
    final bloc = context.read<ChatBloc>();
    final state = bloc.state;
    final override = state is ChatReady
        ? state.transportOverride
        : TransportOverride.auto;

    showModalBottomSheet(
      context: context,
      backgroundColor: VeilColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ChatOptionsSheet(
        friend: widget.friend,
        currentOverride: override,
        onHopFrequency: () {
          Navigator.pop(ctx);
          bloc.add(const ChatFrequencyHopRequested());
        },
        onToggleForceRadio: (force) {
          Navigator.pop(ctx);
          bloc.add(ChatTransportOverrideChanged(
            force ? TransportOverride.forceRadio : TransportOverride.auto,
          ));
        },
      ),
    );
  }
}

// ─── Transport Status Band ─────────────────────────────────────────────────────

class _TransportBand extends StatelessWidget {
  final MessageTransport transport;
  final bool friendOnline;
  final double frequency;
  final double signalDbm;
  const _TransportBand({
    required this.transport, required this.friendOnline,
    required this.frequency, required this.signalDbm,
  });

  @override
  Widget build(BuildContext context) {
    final isRadio  = transport == MessageTransport.radio;
    final color    = friendOnline
        ? (isRadio ? VeilColors.purple : VeilColors.signalGreen)
        : VeilColors.surfaceBorder;
    final bgColor  = friendOnline
        ? (isRadio ? VeilColors.purpleFaint : VeilColors.signalGreenFaint)
        : VeilColors.surface;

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
            isRadio
                ? '📡 ${frequency.toStringAsFixed(1)} MHz'
                : '🌐 Online',
            style: VeilTypography.labelSmall.copyWith(color: color),
          ),
          const Spacer(),
          if (isRadio)
            _SignalStrengthLabel(dbm: signalDbm, color: color),
          const SizedBox(width: 8),
          Text(
            '🔒 E2E Encrypted',
            style: VeilTypography.labelSmall.copyWith(color: VeilColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SignalStrengthLabel extends StatelessWidget {
  final double dbm;
  final Color color;
  const _SignalStrengthLabel({required this.dbm, required this.color});

  @override
  Widget build(BuildContext context) {
    final label = dbm > -70 ? 'Strong'
        : dbm > -90 ? 'Fair'
        : 'Weak';
    return Text('$label (${dbm.toInt()} dBm)',
        style: VeilTypography.labelSmall.copyWith(color: color));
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
  const _MessageBubble({required this.message, required this.showTimestamp});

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
                        message.transport == MessageTransport.radio
                            ? Icons.radio_outlined
                            : Icons.wifi_rounded,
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
                    ],
                  ),
                ],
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
  final VoidCallback onHop;
  const _ComposerBar({
    required this.controller, required this.focusNode, required this.isComposing,
    required this.onChanged, required this.onSend, required this.onHop,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: VeilColors.background,
      padding: EdgeInsets.only(
        left: 16, right: 16, top: 8,
        bottom: MediaQuery.of(context).padding.bottom + 8,
      ),
      child: Row(
        children: [
          // Hop button
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            color: VeilColors.textMuted,
            tooltip: 'Hop frequency',
            onPressed: onHop,
          ),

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

          const SizedBox(width: 8),

          // Send button
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width:  48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isComposing ? VeilColors.purple : VeilColors.surface,
            ),
            child: IconButton(
              icon: Icon(
                Icons.send_rounded,
                size: 20,
                color: isComposing ? Colors.white : VeilColors.textMuted,
              ),
              onPressed: isComposing ? onSend : null,
            ),
          ),
        ],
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
            child: const Icon(Icons.radio_outlined,
                color: VeilColors.purple, size: 38),
          ).animate().scale(curve: Curves.elasticOut, duration: 600.ms),
          const SizedBox(height: 20),
          Text('Veil is ready', style: VeilTypography.headlineSmall)
          .animate(delay: 200.ms).fadeIn(),
          const SizedBox(height: 8),
          Text(
            'Send your first encrypted message to $friendUsername.\nNo internet required.',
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
  final TransportOverride currentOverride;
  final VoidCallback onHopFrequency;
  final ValueChanged<bool> onToggleForceRadio;
  const _ChatOptionsSheet({
    required this.friend,
    required this.currentOverride,
    required this.onHopFrequency,
    required this.onToggleForceRadio,
  });

  @override
  Widget build(BuildContext context) {
    final isForceRadio = currentOverride == TransportOverride.forceRadio;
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
          const SizedBox(height: 4),
          Text('Primary: ${friend.primaryFrequency.toStringAsFixed(1)} MHz',
              style: VeilTypography.bodySmall.copyWith(color: VeilColors.purple)),
          const SizedBox(height: 24),
          _OptionTile(
            icon: isForceRadio
                ? Icons.radio_rounded
                : Icons.auto_mode_rounded,
            label: isForceRadio ? 'Radio only (forced)' : 'Auto transport',
            sub: isForceRadio
                ? 'Tap to allow online when internet is available'
                : 'Online when on internet, radio when not. Tap to lock to radio.',
            onTap: () => onToggleForceRadio(!isForceRadio),
          ),
          _OptionTile(
            icon: Icons.swap_horiz_rounded,
            label: 'Hop Frequency',
            sub: 'Switch to next available channel',
            onTap: onHopFrequency,
          ),
          _OptionTile(
            icon: Icons.shield_outlined,
            label: 'Security Info',
            sub: 'AES-256-GCM + Ed25519',
            onTap: () => Navigator.pop(context),
          ),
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: VeilTypography.titleMedium),
                Text(sub, style: VeilTypography.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
