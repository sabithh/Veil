// Veil RadioPacket Model
// The fundamental unit of communication on the radio layer.

import 'package:equatable/equatable.dart';

enum PacketType {
  beacon,       // Periodic keepalive / presence broadcast
  message,      // Encrypted user message chunk
  ack,          // Acknowledgment
  freqSwitch,   // Frequency change notification
  relay,        // Mesh relay packet
  voiceStart,   // Walkie-talkie PTT press-down (session claim)
  voiceFrame,   // Walkie-talkie audio chunk
  voiceEnd,     // Walkie-talkie PTT release
  unknown,      // Sentinel for forward-compat: any newer type lands here
}

class RadioPacket extends Equatable {
  final String packetId;
  final String fromId;
  final String toId;
  final String encryptedPayload; // AES-256-GCM encrypted, base64
  final String signature;        // Ed25519 signature, base64
  final int    timestamp;        // Unix milliseconds
  final int    hopCount;
  final PacketType type;
  final int    protocolVersion;

  const RadioPacket({
    required this.packetId,
    required this.fromId,
    required this.toId,
    required this.encryptedPayload,
    required this.signature,
    required this.timestamp,
    required this.type,
    this.hopCount = 0,
    this.protocolVersion = 1,
  });

  Map<String, dynamic> toJson() => {
    'pid':   packetId,
    'fid':   fromId,
    'tid':   toId,
    'ep':    encryptedPayload,
    'sig':   signature,
    'ts':    timestamp,
    'hop':   hopCount,
    'typ':   type.index,
    'pv':    protocolVersion,
  };

  factory RadioPacket.fromJson(Map<String, dynamic> json) {
    final typIdx = json['typ'] as int? ?? 0;
    // Forward-compat: any packet type our build doesn't know lands on
    // `unknown` instead of throwing. The receive loop drops it cleanly.
    final type = (typIdx >= 0 && typIdx < PacketType.values.length - 1)
        ? PacketType.values[typIdx]
        : PacketType.unknown;
    return RadioPacket(
      packetId:         json['pid'] as String,
      fromId:           json['fid'] as String,
      toId:             json['tid'] as String,
      encryptedPayload: json['ep']  as String,
      signature:        json['sig'] as String,
      timestamp:        json['ts']  as int,
      hopCount:         json['hop'] as int? ?? 0,
      type:             type,
      protocolVersion:  json['pv']  as int? ?? 1,
    );
  }

  RadioPacket withIncrementedHop() => RadioPacket(
    packetId:         packetId,
    fromId:           fromId,
    toId:             toId,
    encryptedPayload: encryptedPayload,
    signature:        signature,
    timestamp:        timestamp,
    hopCount:         hopCount + 1,
    type:             type,
    protocolVersion:  protocolVersion,
  );

  bool get isExpired {
    const maxAgeMs = 60 * 1000; // 60 seconds
    return DateTime.now().millisecondsSinceEpoch - timestamp > maxAgeMs;
  }

  @override
  List<Object?> get props => [packetId, fromId, toId, timestamp, type];

  @override
  String toString() => 'RadioPacket(id=$packetId, type=$type, hop=$hopCount)';
}
