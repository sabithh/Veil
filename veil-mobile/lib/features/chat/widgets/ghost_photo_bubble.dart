// Ghost Photo Bubble — Chat message bubble for encrypted one-time photo messages.
//
// Sender side:  Shows 🔥 Ghost Photo label with burn receipt status.
// Receiver side: Shows locked dark bubble with 20s countdown ring.
//               Hold finger → fullscreen reveal overlay appears.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../bloc/chat_bloc.dart';
import '../models/message.dart';
import '../../../core/crypto/encryptor.dart';
import 'ghost_hold_viewer.dart';

class GhostPhotoBubble extends StatelessWidget {
  final VeilMessage message;

  const GhostPhotoBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment:
          message.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: message.isMe
          ? _SenderGhostBubble(message: message)
          : _ReceiverGhostBubble(message: message),
    );
  }
}

// ─── Sender Bubble ────────────────────────────────────────────────────────────

class _SenderGhostBubble extends StatelessWidget {
  final VeilMessage message;
  const _SenderGhostBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final burnStatus = message.ghostBurnStatus;
    final isSending  = message.status == MessageStatus.sending;
    final isFailed   = message.status == MessageStatus.failed;

    String label;
    Color labelColor;
    IconData icon;

    if (isSending) {
      label = 'Sending Ghost Photo...';
      labelColor = VeilColors.textMuted;
      icon = Icons.upload_rounded;
    } else if (isFailed) {
      label = 'Failed to send';
      labelColor = VeilColors.danger;
      icon = Icons.error_outline_rounded;
    } else {
      switch (burnStatus) {
        case GhostBurnStatus.pending:
          label = 'Ghost Photo • Waiting...';
          labelColor = VeilColors.purpleLight;
          icon = Icons.local_fire_department_rounded;
        case GhostBurnStatus.seen:
          label = '🔥 Seen & Burned';
          labelColor = VeilColors.purpleLight;
          icon = Icons.local_fire_department_rounded;
        case GhostBurnStatus.expiredUnseen:
          label = '💨 Expired Unseen';
          labelColor = VeilColors.textMuted;
          icon = Icons.air_rounded;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      constraints: const BoxConstraints(maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: burnStatus == GhostBurnStatus.seen
            ? null
            : const LinearGradient(
                colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        color: burnStatus == GhostBurnStatus.seen ? VeilColors.surface : null,
        borderRadius: const BorderRadius.only(
          topLeft:     Radius.circular(18),
          topRight:    Radius.circular(4),
          bottomLeft:  Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        border: burnStatus == GhostBurnStatus.seen
            ? Border.all(color: VeilColors.purple.withValues(alpha: 0.4))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSending)
            const SizedBox(
              width: 14, height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.white,
              ),
            )
          else
            Icon(icon, size: 16,
                color: isFailed ? VeilColors.danger : Colors.white70),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: VeilTypography.bodySmall.copyWith(
                color: isFailed ? labelColor : Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 250.ms);
  }
}

// ─── Receiver Bubble ──────────────────────────────────────────────────────────

class _ReceiverGhostBubble extends StatefulWidget {
  final VeilMessage message;
  const _ReceiverGhostBubble({required this.message});

  @override
  State<_ReceiverGhostBubble> createState() => _ReceiverGhostBubbleState();
}

class _ReceiverGhostBubbleState extends State<_ReceiverGhostBubble>
    with SingleTickerProviderStateMixin {
  late AnimationController _ringController;
  Timer? _countdownTimer;
  int _secondsLeft = 20;

  @override
  void initState() {
    super.initState();
    _ringController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    );

    final deliveredAt = widget.message.ghostDeliveredAt;
    if (deliveredAt != null) {
      final elapsed = DateTime.now().difference(deliveredAt).inSeconds;
      _secondsLeft = (20 - elapsed).clamp(0, 20);
      final progress = 1.0 - (_secondsLeft / 20.0);
      _ringController.value = progress;

      if (_secondsLeft > 0) {
        _ringController.forward();
        _startCountdown();
      }
    }
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _secondsLeft = (_secondsLeft - 1).clamp(0, 20);
        if (_secondsLeft == 0) t.cancel();
      });
    });
  }

  @override
  void dispose() {
    _ringController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _onHoldStart() async {
    final url = widget.message.ghostSignedUrl;
    final key = widget.message.ghostKey;
    if (url == null || key == null) return;

    // Mark as viewed in the bloc
    context.read<ChatBloc>().markGhostViewed(widget.message.id);

    // Download the encrypted blob
    Uint8List? imageBytes;
    try {
      final dio = Dio();
      final response = await dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      if (response.statusCode == 200 && response.data != null) {
        // Decode the base64 encoded ciphertext back to AES encrypted bytes
        final encryptedBlobB64 = utf8.decode(response.data!);
        imageBytes = await VeilEncryptor.decryptBytes(encryptedBlobB64, key);
      }
    } catch (e) {
      debugPrint('Ghost photo download/decrypt failed: $e');
    }

    if (!mounted || imageBytes == null) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (_) => GhostHoldViewer(
        imageBytes:  imageBytes!,
        secondsLeft: _secondsLeft,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isExpired = _secondsLeft <= 0;

    return GestureDetector(
      onLongPressStart: (_) => _onHoldStart(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        constraints: const BoxConstraints(maxWidth: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: VeilColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft:     Radius.circular(4),
            topRight:    Radius.circular(18),
            bottomLeft:  Radius.circular(18),
            bottomRight: Radius.circular(18),
          ),
          border: Border.all(
            color: isExpired
                ? VeilColors.surfaceBorder
                : VeilColors.purple.withValues(alpha: 0.4),
          ),
        ),
        child: isExpired
            ? _expiredContent()
            : _liveContent(),
      ).animate().fadeIn(duration: 250.ms),
    );
  }

  Widget _liveContent() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Countdown ring
        SizedBox(
          width: 38, height: 38,
          child: AnimatedBuilder(
            animation: _ringController,
            builder: (_, __) => Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: 1.0 - _ringController.value,
                  strokeWidth: 2.5,
                  color: VeilColors.purple,
                  backgroundColor: VeilColors.surfaceBorder,
                ),
                Text(
                  '$_secondsLeft',
                  style: VeilTypography.labelSmall.copyWith(
                    color: VeilColors.purpleLight,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      size: 14, color: VeilColors.purpleLight),
                  const SizedBox(width: 4),
                  Text('Ghost Photo',
                      style: VeilTypography.labelSmall.copyWith(
                        color: VeilColors.purpleLight,
                        fontWeight: FontWeight.bold,
                      )),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Hold to reveal',
                style: VeilTypography.labelSmall.copyWith(
                  color: VeilColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _expiredContent() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.air_rounded, size: 16, color: VeilColors.textMuted),
        const SizedBox(width: 8),
        Text(
          '💨 Photo vanished',
          style: VeilTypography.bodySmall
              .copyWith(color: VeilColors.textMuted, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }
}
