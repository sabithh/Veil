// Veil Beacon Service
// Manages periodic beacon broadcasting and detection.
// Beacons are AES-256 encrypted + Ed25519 signed.

import 'dart:async';
import 'dart:convert';
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:uuid/uuid.dart';
import '../../pairing/models/friend_config.dart';
import '../protocol/packet.dart';
import '../../../core/crypto/encryptor.dart';
import '../../../core/crypto/signer.dart';
import '../../../core/crypto/key_manager.dart';
import 'radio_manager.dart';

class BeaconService {
  static const _uuid = Uuid();

  final VeilRadioInterface _radio;
  final KeyManager _keyManager;
  final String _myUserId;

  Timer? _beaconTimer;
  SimpleKeyPair? _cachedKeyPair;
  final Map<String, DateTime> _lastSeenFriends = {};
  final _friendConnectedController = StreamController<String>.broadcast();
  final _friendDisconnectedController = StreamController<String>.broadcast();

  BeaconService({
    required VeilRadioInterface radio,
    required KeyManager keyManager,
    required String myUserId,
  })  : _radio = radio,
        _keyManager = keyManager,
        _myUserId = myUserId;

  Stream<String> get onFriendConnected => _friendConnectedController.stream;
  Stream<String> get onFriendDisconnected => _friendDisconnectedController.stream;

  // ─── Start Beaconing ──────────────────────────────────────────────────────────

  void startBeaconing(List<FriendConfig> friends) {
    stopBeaconing();

    // Beacon every 30 seconds to all known friends
    _beaconTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _broadcastBeacons(friends);
    });

    // Initial beacon immediately
    _broadcastBeacons(friends);
  }

  void stopBeaconing() {
    _beaconTimer?.cancel();
    _beaconTimer = null;
  }

  // ─── Process Incoming Packets ─────────────────────────────────────────────────

  /// Process a received packet from the radio layer.
  /// Returns true if the packet was a valid beacon from a known friend.
  Future<bool> processIncomingPacket(
    RadioPacket packet,
    List<FriendConfig> knownFriends,
  ) async {
    if (packet.type != PacketType.beacon) return false;

    // Find matching friend
    final friend = knownFriends
        .where((f) => f.friendId == packet.fromId)
        .firstOrNull;

    if (friend == null) return false;
    if (packet.isExpired) return false;

    // Verify signature
    final signBytes = VeilSigner.packetSigningBytes(
      packetId:         packet.packetId,
      fromId:           packet.fromId,
      toId:             packet.toId,
      timestamp:        packet.timestamp,
      encryptedPayload: packet.encryptedPayload,
    );

    final valid = await VeilSigner.verify(
      message:         signBytes,
      signatureBase64: packet.signature,
      publicKeyBase64: friend.friendPublicKey,
    );

    if (!valid) return false;

    // Decrypt payload
    try {
      final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
      await VeilEncryptor.decrypt(packet.encryptedPayload, keyBytes);
    } catch (_) {
      return false;
    }

    // Friend is alive!
    final wasConnected = _lastSeenFriends.containsKey(friend.friendId);
    _lastSeenFriends[friend.friendId] = DateTime.now();
    if (!wasConnected) {
      _friendConnectedController.add(friend.friendId);
    }

    // Send ACK back
    await _sendAck(packet, friend);
    return true;
  }

  /// Check for timed-out friends (no beacon in 3× interval)
  void checkTimeouts(List<FriendConfig> friends) {
    final cutoff = DateTime.now().subtract(const Duration(seconds: 90));
    for (final friend in friends) {
      final lastSeen = _lastSeenFriends[friend.friendId];
      if (lastSeen != null && lastSeen.isBefore(cutoff)) {
        _lastSeenFriends.remove(friend.friendId);
        _friendDisconnectedController.add(friend.friendId);
      }
    }
  }

  // ─── Private ──────────────────────────────────────────────────────────────────

  Future<void> _broadcastBeacons(List<FriendConfig> friends) async {
    _cachedKeyPair ??= await _keyManager.loadKeyPair();

    for (final friend in friends) {
      try {
        await _sendBeacon(friend, _cachedKeyPair!);
      } catch (_) {
        // Continue with remaining friends
      }
    }
  }

  Future<void> _sendBeacon(FriendConfig friend, SimpleKeyPair keyPair) async {
    final payload = jsonEncode({
      'type': 'beacon',
      'ts': DateTime.now().millisecondsSinceEpoch,
      'battery': 85, // Would come from BatteryInfo plugin
      'patternHash': friend.beaconPattern,
    });

    final keyBytes  = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
    final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);
    final packetId  = _uuid.v4();

    final signBytes = VeilSigner.packetSigningBytes(
      packetId:         packetId,
      fromId:           _myUserId,
      toId:             friend.friendId,
      timestamp:        DateTime.now().millisecondsSinceEpoch,
      encryptedPayload: encrypted,
    );
    final sig = await VeilSigner.sign(signBytes, keyPair);

    final packet = RadioPacket(
      packetId:         packetId,
      fromId:           _myUserId,
      toId:             friend.friendId,
      encryptedPayload: encrypted,
      signature:        sig,
      timestamp:        DateTime.now().millisecondsSinceEpoch,
      type:             PacketType.beacon,
    );

    await _radio.transmit(packet);
  }

  Future<void> _sendAck(RadioPacket beacon, FriendConfig friend) async {
    final keyPair = _cachedKeyPair ?? await _keyManager.loadKeyPair();
    final payload = jsonEncode({'ack': beacon.packetId, 'ts': DateTime.now().millisecondsSinceEpoch});
    final keyBytes  = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
    final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);
    final packetId  = _uuid.v4();

    final signBytes = VeilSigner.packetSigningBytes(
      packetId: packetId, fromId: _myUserId, toId: friend.friendId,
      timestamp: DateTime.now().millisecondsSinceEpoch, encryptedPayload: encrypted,
    );
    final sig = await VeilSigner.sign(signBytes, keyPair);

    await _radio.transmit(RadioPacket(
      packetId: packetId, fromId: _myUserId, toId: friend.friendId,
      encryptedPayload: encrypted, signature: sig,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      type: PacketType.ack,
    ));
  }

  void dispose() {
    stopBeaconing();
    _friendConnectedController.close();
    _friendDisconnectedController.close();
  }
}
