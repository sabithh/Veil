// Wire-format envelope for a single voice frame.
//
// Two serialization forms:
//   - toJson / fromJson : online + sim radio (bytes are cheap, easier to debug)
//   - toBinary / fromBinary : LoRa (tight 24-byte header + raw codec body)
//
// The envelope itself becomes the PLAINTEXT of an AES-256-GCM ciphertext that
// is then carried in `RadioPacket.encryptedPayload` or `OnlineVoiceFrame.encryptedPayload`.

import 'dart:convert';
import 'dart:typed_data';
import 'package:uuid/uuid.dart';

import '../codec/voice_codec.dart';

enum VoiceKind { start, frame, end }

class VoiceFramePayload {
  /// PTT session id (UUID v4). Rotates on every press-down.
  final String sessionId;

  /// Monotonic sequence number within the session, starting at 0.
  final int seq;

  final VoiceCodec codec;
  final int sampleRate;
  final int timestamp;
  final VoiceKind kind;

  /// Codec-encoded audio. Empty for start/end.
  final Uint8List body;

  /// Optional VU level (0..1). Only meaningful on `frame`. -1 means unset.
  final double rms;

  const VoiceFramePayload({
    required this.sessionId,
    required this.seq,
    required this.codec,
    required this.sampleRate,
    required this.timestamp,
    required this.kind,
    required this.body,
    this.rms = -1,
  });

  // ─── JSON ─────────────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'sid': sessionId,
        'seq': seq,
        'cdc': codec.index,
        'sr': sampleRate,
        'ts': timestamp,
        'k': kind.index,
        if (body.isNotEmpty) 'fr': base64Encode(body),
        if (rms >= 0) 'rms': rms,
      };

  static VoiceFramePayload fromJson(Map<String, dynamic> j) {
    final cdcIdx = j['cdc'] as int? ?? 0;
    final kIdx = j['k'] as int? ?? 1;
    return VoiceFramePayload(
      sessionId: j['sid'] as String,
      seq: j['seq'] as int? ?? 0,
      codec: cdcIdx >= 0 && cdcIdx < VoiceCodec.values.length
          ? VoiceCodec.values[cdcIdx]
          : VoiceCodec.muLaw,
      sampleRate: j['sr'] as int? ?? 8000,
      timestamp: j['ts'] as int? ?? 0,
      kind: kIdx >= 0 && kIdx < VoiceKind.values.length
          ? VoiceKind.values[kIdx]
          : VoiceKind.frame,
      body: j['fr'] is String ? base64Decode(j['fr'] as String) : Uint8List(0),
      rms: (j['rms'] as num?)?.toDouble() ?? -1,
    );
  }

  String toJsonString() => jsonEncode(toJson());
  static VoiceFramePayload fromJsonString(String s) =>
      fromJsonBytes(utf8.encode(s));

  static VoiceFramePayload fromJsonBytes(Uint8List bytes) =>
      fromJson(jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>);

  Uint8List toJsonBytes() => Uint8List.fromList(utf8.encode(toJsonString()));

  // ─── Compact binary (24 B header + body) ─────────────────────────────────
  //
  // byte 0      : version (1)
  // byte 1      : kind (0=start, 1=frame, 2=end)
  // byte 2      : codec index
  // byte 3      : sampleRate / 1000 (uint8, e.g. 4 or 8)
  // bytes 4-7   : seq (uint32 LE)
  // bytes 8-23  : sid (16-byte UUID, big-endian)
  // bytes 24..  : codec body (omit for start/end)

  static const int _kVersion = 1;

  Uint8List toBinary() {
    final sidBytes = _uuidToBytes(sessionId);
    final out = BytesBuilder(copy: false)
      ..addByte(_kVersion)
      ..addByte(kind.index)
      ..addByte(codec.index)
      ..addByte((sampleRate ~/ 1000) & 0xFF);

    final seqBytes = ByteData(4)..setUint32(0, seq, Endian.little);
    out.add(seqBytes.buffer.asUint8List());
    out.add(sidBytes);
    if (body.isNotEmpty) out.add(body);

    return out.toBytes();
  }

  static VoiceFramePayload fromBinary(Uint8List bytes) {
    if (bytes.length < 24) {
      throw const FormatException('Voice envelope too short');
    }
    final version = bytes[0];
    if (version != _kVersion) {
      throw FormatException('Unsupported voice envelope version: $version');
    }
    final kIdx = bytes[1];
    final cdcIdx = bytes[2];
    final srKilo = bytes[3];
    final seqView =
        ByteData.sublistView(bytes, 4, 8).getUint32(0, Endian.little);
    final sid = _bytesToUuid(Uint8List.sublistView(bytes, 8, 24));
    final body = bytes.length > 24
        ? Uint8List.sublistView(bytes, 24)
        : Uint8List(0);

    return VoiceFramePayload(
      sessionId: sid,
      seq: seqView,
      codec: cdcIdx < VoiceCodec.values.length
          ? VoiceCodec.values[cdcIdx]
          : VoiceCodec.muLaw,
      sampleRate: srKilo * 1000,
      timestamp: 0, // not carried in binary form to save bytes
      kind: kIdx < VoiceKind.values.length
          ? VoiceKind.values[kIdx]
          : VoiceKind.frame,
      body: body,
    );
  }

  // ─── UUID helpers ─────────────────────────────────────────────────────────

  static Uint8List _uuidToBytes(String uuid) {
    final hex = uuid.replaceAll('-', '');
    if (hex.length != 32) {
      throw FormatException('Invalid UUID: $uuid');
    }
    final out = Uint8List(16);
    for (var i = 0; i < 16; i++) {
      out[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return out;
  }

  static String _bytesToUuid(Uint8List bytes) {
    final hex = StringBuffer();
    for (var i = 0; i < 16; i++) {
      hex.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    final s = hex.toString();
    return '${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-'
        '${s.substring(16, 20)}-${s.substring(20)}';
  }
}

/// Generate a fresh session id.
String newVoiceSessionId() => const Uuid().v4();
