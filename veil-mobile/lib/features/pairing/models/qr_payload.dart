import 'dart:convert';

class QrPayload {
  final String userId;
  final String username;
  final String signingPublicKey;
  final String ephemeralPublicKey;
  final int timestamp;

  QrPayload({
    required this.userId,
    required this.username,
    required this.signingPublicKey,
    required this.ephemeralPublicKey,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': userId,
        'u': username,
        'sp': signingPublicKey,
        'ep': ephemeralPublicKey,
        't': timestamp,
      };

  factory QrPayload.fromJson(Map<String, dynamic> json) => QrPayload(
        userId: json['id'] as String,
        username: json['u'] as String,
        signingPublicKey: json['sp'] as String,
        ephemeralPublicKey: json['ep'] as String,
        timestamp: json['t'] as int,
      );

  String toBase64() {
    final bytes = utf8.encode(jsonEncode(toJson()));
    return base64Encode(bytes);
  }

  factory QrPayload.fromBase64(String base64Str) {
    try {
      final jsonStr = utf8.decode(base64Decode(base64Str));
      return QrPayload.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);
    } catch (e) {
      throw const FormatException('Invalid QR Payload format');
    }
  }
}
