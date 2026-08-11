// Veil Mesh Router
// Routes packets through relay friends when direct connection unavailable.
// Max 5 hops, TTL enforced, each hop verifies sender signature.
// Store-and-forward: failed relay transmissions are queued in MeshOutbox
// and retried when the relay friend next comes online (beacon received).

import 'dart:collection';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';
import '../../pairing/models/friend_config.dart';
import '../protocol/packet.dart';
import '../../../core/crypto/encryptor.dart';
import '../../../core/crypto/signer.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/storage/local_db.dart';
import 'radio_manager.dart';
import '../../../core/constants/app_constants.dart';

/// TTL for queued packets — dropped after 24 hours.
const Duration _kOutboxTtl = Duration(hours: 24);

/// Max delivery attempts before giving up on a stored packet.
const int _kMaxAttempts = 5;

class MeshRouter {
  static const _uuid = Uuid();
  static const int _maxSeenIds = 4096;

  final VeilRadioInterface _radio;
  final KeyManager _keyManager;
  final VeilLocalDatabase _db;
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
    required VeilLocalDatabase db,
    required String myUserId,
  })  : _radio = radio,
        _keyManager = keyManager,
        _db = db,
        _myUserId = myUserId;

  // ─── Startup sweep ────────────────────────────────────────────────────────────

  /// Call once on app startup to discard packets past their TTL.
  Future<void> sweepExpiredOutbox() => _db.sweepExpiredOutbox();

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
      if (relay.friendId == packet.fromId ||
          relay.friendId == targetFriend.friendId) {
        continue;
      }

      try {
        final relayPacket =
            await _createRelayPacket(packet, relay, targetFriend);
        await _radio.transmit(relayPacket);
        return true;
      } catch (e, st) {
        developer.log(
          'MeshRouter relay transmit failed — queuing in outbox',
          name: 'MeshRouter',
          error: e,
          stackTrace: st,
        );
        // ── Store-and-Forward: queue for retry when relay comes back online ──
        await _enqueueForRelay(packet, relay, targetFriend);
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
    final sender =
        knownFriends.where((f) => f.friendId == packet.fromId).firstOrNull;
    if (sender == null) return null;

    // Decrypt relay wrapper to get target + inner packet
    try {
      final keyBytes = VeilEncryptor.keyFromBase64(sender.sharedEncryptionKey);
      final decrypted =
          await VeilEncryptor.decrypt(packet.encryptedPayload, keyBytes);
      final wrapper = jsonDecode(decrypted) as Map<String, dynamic>;

      final targetId = wrapper['targetId'] as String;
      final innerPacket =
          RadioPacket.fromJson(wrapper['innerPacket'] as Map<String, dynamic>);

      // If we are the final destination, deliver
      if (targetId == _myUserId) {
        return innerPacket;
      }

      // Otherwise forward to the target if we know them
      final target =
          knownFriends.where((f) => f.friendId == targetId).firstOrNull;
      if (target != null) {
        try {
          final forwarded = await _createRelayPacket(innerPacket, target, target);
          await _radio.transmit(forwarded);
          developer.log(
            'MeshRouter successfully forwarded packet to $targetId',
            name: 'MeshRouter',
          );
        } catch (e, st) {
          developer.log(
            'MeshRouter forward failed — queuing in outbox for $targetId',
            name: 'MeshRouter',
            error: e,
            stackTrace: st,
          );
          await _enqueueForRelay(innerPacket, target, target);
        }
      } else {
        developer.log(
          'MeshRouter drop: target $targetId not a known friend',
          name: 'MeshRouter',
        );
      }
    } catch (e, st) {
      developer.log(
        'MeshRouter processRelayPacket failed',
        name: 'MeshRouter',
        error: e,
        stackTrace: st,
      );
    }

    return null;
  }

  // ─── Drain outbox when a relay comes back online ──────────────────────────────

  /// Call this whenever a beacon is received from [relayFriend].
  /// Attempts to deliver any queued packets that were waiting for this relay.
  Future<void> onRelayBeaconReceived(FriendConfig relayFriend) async {
    final pending = await _db.getPendingForRelay(relayFriend.friendId);
    if (pending.isEmpty) return;

    developer.log(
      'MeshRouter: draining ${pending.length} outbox packet(s) via ${relayFriend.friendUsername}',
      name: 'MeshRouter',
    );

    for (final entry in pending) {
      if (entry.attempts >= _kMaxAttempts) {
        // Give up — relay has been tried too many times.
        await _db.removeOutboxEntry(entry.packetId);
        continue;
      }

      try {
        final packet = RadioPacket.fromJson(
            jsonDecode(entry.payload) as Map<String, dynamic>);
        await _radio.transmit(packet);
        await _db.removeOutboxEntry(entry.packetId);
        developer.log(
          'MeshRouter: delivered outbox packet ${entry.packetId}',
          name: 'MeshRouter',
        );
      } catch (e, st) {
        // Still failing — increment attempts so we eventually give up.
        await _db.incrementOutboxAttempts(entry.packetId);
        developer.log(
          'MeshRouter: outbox delivery failed (attempt ${entry.attempts + 1})',
          name: 'MeshRouter',
          error: e,
          stackTrace: st,
        );
      }
    }
  }

  // ─── Private ──────────────────────────────────────────────────────────────────

  Future<void> _enqueueForRelay(
    RadioPacket inner,
    FriendConfig relay,
    FriendConfig target,
  ) async {
    try {
      final relayPacket = await _createRelayPacket(inner, relay, target);
      final expiresAt = DateTime.now().add(_kOutboxTtl);
      await _db.enqueueOutbox(MeshOutboxCompanion.insert(
        packetId: relayPacket.packetId,
        toId: target.friendId,
        relayId: relay.friendId,
        payload: jsonEncode(relayPacket.toJson()),
        expiresAt: expiresAt,
        attempts: const Value(0),
      ));
    } catch (e, st) {
      developer.log(
        'MeshRouter: failed to enqueue outbox entry',
        name: 'MeshRouter',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<RadioPacket> _createRelayPacket(
    RadioPacket inner,
    FriendConfig relay,
    FriendConfig target,
  ) async {
    _cachedKeyPair ??= await _keyManager.loadKeyPair();
    final keyPair = _cachedKeyPair!;

    final wrapper = jsonEncode({
      'targetId': target.friendId,
      'innerPacket': inner.toJson(),
    });

    final keyBytes = VeilEncryptor.keyFromBase64(relay.sharedEncryptionKey);
    final encrypted = await VeilEncryptor.encrypt(wrapper, keyBytes);
    final packetId = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;

    final signBytes = VeilSigner.packetSigningBytes(
      packetId: packetId,
      fromId: _myUserId,
      toId: relay.friendId,
      timestamp: now,
      encryptedPayload: encrypted,
    );
    final sig = await VeilSigner.sign(signBytes, keyPair);

    return RadioPacket(
      packetId: packetId,
      fromId: _myUserId,
      toId: relay.friendId,
      encryptedPayload: encrypted,
      signature: sig,
      timestamp: now,
      hopCount: inner.hopCount + 1,
      type: PacketType.relay,
    );
  }
}
