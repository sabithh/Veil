// Veil Online Transport
// E2EE ephemeral messaging over Supabase Realtime broadcast.
// Server only sees opaque ciphertext; nothing is persisted to Postgres.
//
// Three frame types share one channel per friend pair:
//   'msg' : final committed message (auto-vanishes 5 s after reception)
//   'typ' : live composing delta (full-text replace, encrypted)
//   'ack' : delivery acknowledgement (signed, no encrypted payload)
//
// Channel name is derived deterministically from the sorted pair of user IDs
// so both peers join the same broadcast topic without coordination.

import 'dart:async';
import 'dart:developer' as developer;
import 'package:supabase_flutter/supabase_flutter.dart';

// ─── Frame types ──────────────────────────────────────────────────────────────

class OnlineMessageFrame {
  final String packetId;
  final String fromId;
  final String toId;
  final int    timestamp;
  final String encryptedPayload;
  final String signature;

  OnlineMessageFrame({
    required this.packetId,
    required this.fromId,
    required this.toId,
    required this.timestamp,
    required this.encryptedPayload,
    required this.signature,
  });

  Map<String, dynamic> toJson() => {
        'id':  packetId,
        'fr':  fromId,
        'to':  toId,
        'ts':  timestamp,
        'ct':  encryptedPayload,
        'sig': signature,
      };

  static OnlineMessageFrame fromJson(Map<String, dynamic> j) =>
      OnlineMessageFrame(
        packetId:         j['id']  as String,
        fromId:           j['fr']  as String,
        toId:             j['to']  as String,
        timestamp:        j['ts']  as int,
        encryptedPayload: j['ct']  as String,
        signature:        j['sig'] as String,
      );
}

class OnlineTypingFrame {
  final String sessionId;
  final int    seq;
  final String fromId;
  final String toId;
  final int    timestamp;
  final String encryptedPayload; // empty string == cleared
  final String signature;
  final bool   cleared;

  OnlineTypingFrame({
    required this.sessionId,
    required this.seq,
    required this.fromId,
    required this.toId,
    required this.timestamp,
    required this.encryptedPayload,
    required this.signature,
    required this.cleared,
  });

  Map<String, dynamic> toJson() => {
        'sid': sessionId,
        'sq':  seq,
        'fr':  fromId,
        'to':  toId,
        'ts':  timestamp,
        'ct':  encryptedPayload,
        'sig': signature,
        'cl':  cleared,
      };

  static OnlineTypingFrame fromJson(Map<String, dynamic> j) =>
      OnlineTypingFrame(
        sessionId:        j['sid'] as String,
        seq:              j['sq']  as int,
        fromId:           j['fr']  as String,
        toId:             j['to']  as String,
        timestamp:        j['ts']  as int,
        encryptedPayload: (j['ct'] as String?) ?? '',
        signature:        j['sig'] as String,
        cleared:          (j['cl'] as bool?) ?? false,
      );
}

/// Delivery acknowledgement: signed by the receiver, contains no message text.
/// The sender verifies the signature to know the friend actually received the message.
class OnlineAckFrame {
  final String originalId; // packetId of the message being acknowledged
  final String fromId;
  final String toId;
  final int    timestamp;
  final String signature;

  OnlineAckFrame({
    required this.originalId,
    required this.fromId,
    required this.toId,
    required this.timestamp,
    required this.signature,
  });

  Map<String, dynamic> toJson() => {
        'oid': originalId,
        'fr':  fromId,
        'to':  toId,
        'ts':  timestamp,
        'sig': signature,
      };

  static OnlineAckFrame fromJson(Map<String, dynamic> j) => OnlineAckFrame(
        originalId: j['oid'] as String,
        fromId:     j['fr']  as String,
        toId:       j['to']  as String,
        timestamp:  j['ts']  as int,
        signature:  j['sig'] as String,
      );
}

// ─── Transport ────────────────────────────────────────────────────────────────

class OnlineTransport {
  static const _eventMessage      = 'msg';
  static const _eventTyping       = 'typ';
  static const _eventAck          = 'ack';
  static const _eventPresenceJoin = 'pjoin';
  static const _eventPresenceLeave= 'pleave';
  static const _eventPresencePing = 'pping';

  // Friend is considered gone after this many seconds without a ping.
  static const _presenceTimeoutSec = 35;
  // How often we broadcast our own ping while in the chat.
  static const _pingIntervalSec    = 20;

  final SupabaseClient _client;

  RealtimeChannel? _channel;
  String? _myId;
  String? _friendId;

  final _messages  = StreamController<OnlineMessageFrame>.broadcast();
  final _typing    = StreamController<OnlineTypingFrame>.broadcast();
  final _acks      = StreamController<OnlineAckFrame>.broadcast();
  final _presence  = StreamController<bool>.broadcast();

  Timer? _pingTimer;
  Timer? _presenceTimeoutTimer;

  OnlineTransport({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Stream<OnlineMessageFrame> get incomingMessages => _messages.stream;
  Stream<OnlineTypingFrame>  get incomingTyping   => _typing.stream;
  Stream<OnlineAckFrame>     get incomingAcks     => _acks.stream;
  /// Emits true when the friend opens chat, false when they leave or time out.
  Stream<bool>               get friendPresence   => _presence.stream;

  bool get isConnected => _channel != null;

  Future<void> connect({
    required String myId,
    required String friendId,
  }) async {
    if (_channel != null && _myId == myId && _friendId == friendId) return;
    await disconnect();

    _myId     = myId;
    _friendId = friendId;

    final topic = _topicFor(myId, friendId);
    final ch    = _client.channel(topic);

    ch.onBroadcast(
      event: _eventMessage,
      callback: (payload) {
        final inner = _unwrap(payload);
        try {
          final frame = OnlineMessageFrame.fromJson(inner);
          if (frame.fromId == _myId) return;
          _messages.add(frame);
        } catch (e, st) {
          developer.log('Failed to decode online msg frame',
              name: 'OnlineTransport', error: e, stackTrace: st);
        }
      },
    );

    ch.onBroadcast(
      event: _eventTyping,
      callback: (payload) {
        final inner = _unwrap(payload);
        try {
          final frame = OnlineTypingFrame.fromJson(inner);
          if (frame.fromId == _myId) return;
          _typing.add(frame);
        } catch (e, st) {
          developer.log('Failed to decode online typing frame',
              name: 'OnlineTransport', error: e, stackTrace: st);
        }
      },
    );

    ch.onBroadcast(
      event: _eventAck,
      callback: (payload) {
        final inner = _unwrap(payload);
        try {
          final frame = OnlineAckFrame.fromJson(inner);
          if (frame.fromId == _myId) return;
          _acks.add(frame);
        } catch (e, st) {
          developer.log('Failed to decode online ack frame',
              name: 'OnlineTransport', error: e, stackTrace: st);
        }
      },
    );

    // ── Presence ──────────────────────────────────────────────────────────────
    void handleFriendPresence(Map<String, dynamic> payload) {
      final from = _unwrap(payload)['uid'] as String?;
      if (from == null || from == _myId) return;
      _presence.add(true);
      _resetPresenceTimeout();
    }

    ch.onBroadcast(event: _eventPresenceJoin,  callback: handleFriendPresence);
    ch.onBroadcast(event: _eventPresencePing,  callback: handleFriendPresence);
    ch.onBroadcast(
      event: _eventPresenceLeave,
      callback: (payload) {
        final from = _unwrap(payload)['uid'] as String?;
        if (from == null || from == _myId) return;
        _cancelPresenceTimeout();
        _presence.add(false);
      },
    );

    ch.subscribe((status, _) async {
      if (status == RealtimeSubscribeStatus.subscribed) {
        // Announce ourselves immediately so the friend's UI lights up.
        await _sendPresence(_eventPresenceJoin);
        // Then keep pinging on a regular interval.
        _pingTimer?.cancel();
        _pingTimer = Timer.periodic(
          const Duration(seconds: _pingIntervalSec),
          (_) => _sendPresence(_eventPresencePing),
        );
      }
    });
    _channel = ch;
  }

  void _resetPresenceTimeout() {
    _presenceTimeoutTimer?.cancel();
    _presenceTimeoutTimer = Timer(
      const Duration(seconds: _presenceTimeoutSec),
      () => _presence.add(false),
    );
  }

  void _cancelPresenceTimeout() {
    _presenceTimeoutTimer?.cancel();
    _presenceTimeoutTimer = null;
  }

  Future<void> _sendPresence(String event) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: event,
        payload: {'uid': _myId},
      );
    } catch (_) {}
  }

  Future<void> sendMessage(OnlineMessageFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventMessage,
        payload: frame.toJson(),
      );
    } catch (e) {
      developer.log('sendMessage failed', name: 'OnlineTransport', error: e);
    }
  }

  Future<void> sendTyping(OnlineTypingFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventTyping,
        payload: frame.toJson(),
      );
    } catch (_) {}
  }

  Future<void> sendAck(OnlineAckFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventAck,
        payload: frame.toJson(),
      );
    } catch (_) {}
  }

  Future<void> disconnect() async {
    _pingTimer?.cancel();
    _pingTimer = null;
    _cancelPresenceTimeout();

    // Tell the friend we're leaving before tearing down the channel.
    await _sendPresence(_eventPresenceLeave);

    final ch = _channel;
    _channel  = null;
    _myId     = null;
    _friendId = null;
    if (ch != null) {
      try { await _client.removeChannel(ch); } catch (_) {}
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _messages.close();
    await _typing.close();
    await _acks.close();
    await _presence.close();
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  static String _topicFor(String a, String b) {
    final sorted = [a, b]..sort();
    return 'veil:dm:${sorted[0]}:${sorted[1]}';
  }

  static Map<String, dynamic> _unwrap(Map<String, dynamic> payload) {
    final inner = payload['payload'];
    if (inner is Map<String, dynamic>) return inner;
    return payload;
  }
}
