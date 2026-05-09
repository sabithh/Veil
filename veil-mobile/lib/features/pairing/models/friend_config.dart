// Veil FriendConfig Model
// Stored locally — never transmitted to server after pairing.

import 'package:equatable/equatable.dart';

enum RadioConnectionStatus { offline, connecting, connected, veilRadio }

class FriendConfig extends Equatable {
  final String id;
  final String friendId;
  final String friendUsername;
  final String friendPublicKey;
  final String sharedEncryptionKey; // base64 AES-256
  final double primaryFrequency;    // MHz
  final List<double> backupFrequencies;
  final String beaconPattern;
  final int beaconIntervalSeconds;
  final int protocolVersion;
  final DateTime pairedAt;

  const FriendConfig({
    required this.id,
    required this.friendId,
    required this.friendUsername,
    required this.friendPublicKey,
    required this.sharedEncryptionKey,
    required this.primaryFrequency,
    required this.backupFrequencies,
    required this.beaconPattern,
    this.beaconIntervalSeconds = 30,
    this.protocolVersion = 1,
    required this.pairedAt,
  });

  Map<String, dynamic> toJson() => {
    'id':                    id,
    'friendId':              friendId,
    'friendUsername':        friendUsername,
    'friendPublicKey':       friendPublicKey,
    'sharedEncryptionKey':   sharedEncryptionKey,
    'primaryFrequency':      primaryFrequency,
    'backupFrequencies':     backupFrequencies,
    'beaconPattern':         beaconPattern,
    'beaconIntervalSeconds': beaconIntervalSeconds,
    'protocolVersion':       protocolVersion,
    'pairedAt':              pairedAt.toIso8601String(),
  };

  factory FriendConfig.fromJson(Map<String, dynamic> json) => FriendConfig(
    id:                    json['id'] as String,
    friendId:              json['friendId'] as String,
    friendUsername:        json['friendUsername'] as String,
    friendPublicKey:       json['friendPublicKey'] as String,
    sharedEncryptionKey:   json['sharedEncryptionKey'] as String,
    primaryFrequency:      (json['primaryFrequency'] as num).toDouble(),
    backupFrequencies:     (json['backupFrequencies'] as List)
        .map((e) => (e as num).toDouble()).toList(),
    beaconPattern:         json['beaconPattern'] as String,
    beaconIntervalSeconds: json['beaconIntervalSeconds'] as int? ?? 30,
    protocolVersion:       json['protocolVersion'] as int? ?? 1,
    pairedAt:              DateTime.parse(json['pairedAt'] as String),
  );

  FriendConfig copyWith({
    double? primaryFrequency,
    List<double>? backupFrequencies,
    int? beaconIntervalSeconds,
  }) {
    return FriendConfig(
      id:                    id,
      friendId:              friendId,
      friendUsername:        friendUsername,
      friendPublicKey:       friendPublicKey,
      sharedEncryptionKey:   sharedEncryptionKey,
      primaryFrequency:      primaryFrequency ?? this.primaryFrequency,
      backupFrequencies:     backupFrequencies ?? this.backupFrequencies,
      beaconPattern:         beaconPattern,
      beaconIntervalSeconds: beaconIntervalSeconds ?? this.beaconIntervalSeconds,
      protocolVersion:       protocolVersion,
      pairedAt:              pairedAt,
    );
  }

  @override
  List<Object?> get props => [id, friendId, primaryFrequency, protocolVersion];

  @override
  String toString() => 'FriendConfig(friend=$friendUsername, freq=${primaryFrequency}MHz)';
}
