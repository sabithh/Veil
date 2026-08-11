// Veil Message Model

import 'dart:typed_data';
import 'package:equatable/equatable.dart';

enum MessageStatus { sending, sent, delivered, failed, read }
enum MessageTransport { online, radio }
enum MessageType { text, ghostPhoto }

/// Receipt status for ghost photos — visible only on the sender's bubble.
enum GhostBurnStatus {
  /// Delivered, waiting to be viewed or expire.
  pending,
  /// Receiver held and saw the photo.
  seen,
  /// Timer expired before the receiver held to view.
  expiredUnseen,
}

class VeilMessage extends Equatable {
  final String id;
  final String conversationId;
  final String fromId;
  final String toId;
  final String plaintext;
  final MessageStatus status;
  final MessageTransport transport;
  final DateTime timestamp;
  final bool isMe;
  // Online-mode only: when null the bubble persists. When set, the bloc
  // schedules removal from the in-memory list once this moment passes.
  final DateTime? expiresAt;

  // ─── Ghost Photo fields ─────────────────────────────────────────────────────
  final MessageType messageType;

  /// AES-256-GCM key for the ghost photo blob — held in RAM only, never stored.
  /// Non-null only on receiver side while the message is alive.
  final Uint8List? ghostKey;

  /// Short-lived signed URL pointing to the encrypted blob in ghost-photos bucket.
  final String? ghostSignedUrl;

  /// When the ghost photo was delivered — 20s countdown starts here.
  final DateTime? ghostDeliveredAt;

  /// Whether the receiver ever held to view.
  final bool ghostViewed;

  /// Burn receipt status — relevant only on sender side.
  final GhostBurnStatus ghostBurnStatus;

  const VeilMessage({
    required this.id,
    required this.conversationId,
    required this.fromId,
    required this.toId,
    required this.plaintext,
    required this.status,
    required this.transport,
    required this.timestamp,
    required this.isMe,
    this.expiresAt,
    this.messageType = MessageType.text,
    this.ghostKey,
    this.ghostSignedUrl,
    this.ghostDeliveredAt,
    this.ghostViewed = false,
    this.ghostBurnStatus = GhostBurnStatus.pending,
  });

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  bool get isGhostPhoto => messageType == MessageType.ghostPhoto;

  /// Seconds remaining until ghost photo self-destructs. Null if not a ghost.
  int? get ghostSecondsLeft {
    if (!isGhostPhoto || ghostDeliveredAt == null) return null;
    final elapsed = DateTime.now().difference(ghostDeliveredAt!).inSeconds;
    final left = 20 - elapsed;
    return left.clamp(0, 20);
  }

  VeilMessage copyWith({
    MessageStatus? status,
    MessageTransport? transport,
    DateTime? expiresAt,
    Uint8List? ghostKey,
    String? ghostSignedUrl,
    DateTime? ghostDeliveredAt,
    bool? ghostViewed,
    GhostBurnStatus? ghostBurnStatus,
  }) {
    return VeilMessage(
      id:               id,
      conversationId:   conversationId,
      fromId:           fromId,
      toId:             toId,
      plaintext:        plaintext,
      status:           status ?? this.status,
      transport:        transport ?? this.transport,
      timestamp:        timestamp,
      isMe:             isMe,
      expiresAt:        expiresAt ?? this.expiresAt,
      messageType:      messageType,
      ghostKey:         ghostKey ?? this.ghostKey,
      ghostSignedUrl:   ghostSignedUrl ?? this.ghostSignedUrl,
      ghostDeliveredAt: ghostDeliveredAt ?? this.ghostDeliveredAt,
      ghostViewed:      ghostViewed ?? this.ghostViewed,
      ghostBurnStatus:  ghostBurnStatus ?? this.ghostBurnStatus,
    );
  }

  @override
  List<Object?> get props => [
        id, conversationId, fromId, toId, plaintext,
        status, transport, timestamp, isMe, expiresAt,
        messageType, ghostSignedUrl, ghostDeliveredAt,
        ghostViewed, ghostBurnStatus,
      ];
}
