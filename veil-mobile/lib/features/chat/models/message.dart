// Veil Message Model

import 'package:equatable/equatable.dart';

enum MessageStatus { sending, sent, delivered, failed, read }
enum MessageTransport { online, radio }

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
  });

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  VeilMessage copyWith({
    MessageStatus? status,
    MessageTransport? transport,
    DateTime? expiresAt,
  }) {
    return VeilMessage(
      id:             id,
      conversationId: conversationId,
      fromId:         fromId,
      toId:           toId,
      plaintext:      plaintext,
      status:         status ?? this.status,
      transport:      transport ?? this.transport,
      timestamp:      timestamp,
      isMe:           isMe,
      expiresAt:      expiresAt ?? this.expiresAt,
    );
  }

  @override
  List<Object?> get props => [
        id, conversationId, fromId, toId, plaintext,
        status, transport, timestamp, isMe, expiresAt,
      ];
}
