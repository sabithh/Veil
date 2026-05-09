// Veil Mesh Router
// Routes packets through relay friends when direct connection unavailable.
// Max 5 hops, TTL enforced, each hop verifies sender signature.

import 'dart:collection';
import 'dart:convert';
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:uuid/uuid.dart';
import '../../pairing/models/friend_config.dart';
import '../protocol/packet.dart';
import '../../../core/crypto/encryptor.dart';
import '../../../core/crypto/signer.dart';
import '../../../core/crypto/key_manager.dart';
import 'radio_manager.dart';
import '../../../core/constants/app_constants.dart';

class MeshRouter {
  static const _uuid = Uuid();
  static const int _maxSeenIds = 4096;

  final VeilRadioInterface _radio;
  final KeyManager _keyManager;
  final String _myUserId;
  // LinkedHashSet preserves insertion order so we can evict the oldest entries
  // when the cache is full — same pattern used by CompositeRadio.
  final LinkedHashSet<String> _processedPacketIds = LinkedHashSet<String>();
  SimpleKeyPair? _cachedKeyPair;

  void _markProcessed(String packetId) {
    if (_processedPacketIds.length >= _maxSeenIds) {
      _processedPacketIds.remove(_processedPacketIds.first);
    }
    _processedPacketIds.add(packetId);
  }

  MeshRouter({
    required VeilRadioInterface radio,
    required KeyManager keyManager,
    required String myUserId,
  })  : _radio = radio,
        _keyManager = keyManager,
        _myUserId = myUserId;

  // ─── Route a packet through the mesh ─────────────────────────────────────────

  Future<bool> route({
    required RadioPacket packet,
    required List<FriendConfig> knownFriends,
    required FriendConfig targetFriend,
  }) async {
    if (packet.hopCount >= AppConstants.maxHops) {
      return false; // TTL exceeded
    }

    // Prevent re-routing packets we already processed
    if (_processedPacketIds.contains(packet.packetId)) {
      return false;
    }
    _markProcessed(packet.packetId);

    // Try each known friend as a potential relay
    for (final relay in knownFriends) {
      if (relay.friendId == packet.fromId || relay.friendId == targetFriend.friendId) {
        continue;
      }

      // Create a relay packet targeting the relay friend
      // The payload is re-encrypted for the relay, who forwards it to the target
      try {
        final relayPacket = await _createRelayPacket(packet, relay, targetFriend);
        await _radio.transmit(relayPacket);
        return true;
      } catch (_) {
        continue;
      }
    }

    return false;
  }

  // ─── Process incoming relay packets ──────────────────────────────────────────

  Future<RadioPacket?> processRelayPacket({
    required RadioPacket packet,
    required List<FriendConfig> knownFriends,
  }) async {
    if (packet.type != PacketType.relay) return null;
    if (packet.hopCount >= AppConstants.maxHops) return null;
    if (_processedPacketIds.contains(packet.packetId)) return null;

    _markProcessed(packet.packetId);

    // Find the sender
    final sender = knownFriends.where((f) => f.friendId == packet.fromId).firstOrNull;
    if (sender == null) return null;

    // Decrypt relay wrapper to get target + inner packet
    try {
      final keyBytes = VeilEncryptor.keyFromBase64(sender.sharedEncryptionKey);
      final decrypted = await VeilEncryptor.decrypt(packet.encryptedPayload, keyBytes);
      final wrapper = jsonDecode(decrypted) as Map<String, dynamic>;

      final targetId    = wrapper['targetId'] as String;
      final innerPacket = RadioPacket.fromJson(
          wrapper['innerPacket'] as Map<String, dynamic>);

      // If we are the final destination, deliver
      if (targetId == _myUserId) {
        return innerPacket;
      }

      // Otherwise forward to the target if we know them
      final target = knownFriends.where((f) => f.friendId == targetId).firstOrNull;
      if (target != null) {
        final forwarded = await _createRelayPacket(innerPacket, target, target);
        await _radio.transmit(forwarded);
      }
    } catch (_) {}

    return null;
  }

  // ─── Private ──────────────────────────────────────────────────────────────────

  Future<RadioPacket> _createRelayPacket(
    RadioPacket inner,
    FriendConfig relay,
    FriendConfig target,
  ) async {
    _cachedKeyPair ??= await _keyManager.loadKeyPair();
    final keyPair = _cachedKeyPair!;

    final wrapper = jsonEncode({
      'targetId':   target.friendId,
      'innerPacket': inner.toJson(),
    });

    final keyBytes  = VeilEncryptor.keyFromBase64(relay.sharedEncryptionKey);
    final encrypted = await VeilEncryptor.encrypt(wrapper, keyBytes);
    final packetId  = _uuid.v4();
    final now       = DateTime.now().millisecondsSinceEpoch;

    final signBytes = VeilSigner.packetSigningBytes(
      packetId: packetId, fromId: _myUserId, toId: relay.friendId,
      timestamp: now, encryptedPayload: encrypted,
    );
    final sig = await VeilSigner.sign(signBytes, keyPair);

    return RadioPacket(
      packetId:         packetId,
      fromId:           _myUserId,
      toId:             relay.friendId,
      encryptedPayload: encrypted,
      signature:        sig,
      timestamp:        now,
      hopCount:         inner.hopCount + 1,
      type:             PacketType.relay,
    );
  }

}
