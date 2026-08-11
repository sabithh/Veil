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
  final int timestamp;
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
        'id': packetId,
        'fr': fromId,
        'to': toId,
        'ts': timestamp,
        'ct': encryptedPayload,
        'sig': signature,
      };

  static OnlineMessageFrame fromJson(Map<String, dynamic> j) =>
      OnlineMessageFrame(
        packetId: j['id'] as String,
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        timestamp: j['ts'] as int,
        encryptedPayload: j['ct'] as String,
        signature: j['sig'] as String,
      );
}

class OnlineTypingFrame {
  final String sessionId;
  final int seq;
  final String fromId;
  final String toId;
  final int timestamp;
  final String encryptedPayload; // empty string == cleared
  final String signature;
  final bool cleared;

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
        'sq': seq,
        'fr': fromId,
        'to': toId,
        'ts': timestamp,
        'ct': encryptedPayload,
        'sig': signature,
        'cl': cleared,
      };

  static OnlineTypingFrame fromJson(Map<String, dynamic> j) =>
      OnlineTypingFrame(
        sessionId: j['sid'] as String,
        seq: j['sq'] as int,
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        timestamp: j['ts'] as int,
        encryptedPayload: (j['ct'] as String?) ?? '',
        signature: j['sig'] as String,
        cleared: (j['cl'] as bool?) ?? false,
      );
}

/// Walkie-talkie voice frame. Carries one envelope of streamed audio (or a
/// start/end marker). AES-GCM authenticates the body; per-frame Ed25519 would
/// be CPU-prohibitive at 50 Hz.
class OnlineVoiceFrame {
  final String fromId;
  final String toId;
  final int timestamp;
  final String encryptedPayload; // base64(AES-GCM(VoiceFramePayload bytes))

  OnlineVoiceFrame({
    required this.fromId,
    required this.toId,
    required this.timestamp,
    required this.encryptedPayload,
  });

  Map<String, dynamic> toJson() => {
        'fr': fromId,
        'to': toId,
        'ts': timestamp,
        'ct': encryptedPayload,
      };

  static OnlineVoiceFrame fromJson(Map<String, dynamic> j) => OnlineVoiceFrame(
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        timestamp: j['ts'] as int,
        encryptedPayload: j['ct'] as String,
      );
}

/// Ghost image frame: encrypted image blob reference + ephemeral AES key,
/// both wrapped inside the outer X25519-derived AES envelope.
class OnlineGhostImageFrame {
  final String packetId;
  final String fromId;
  final String toId;
  final int timestamp;
  final String encryptedPayload; // outer AES-GCM envelope (same as 'msg')
  final String signature;

  OnlineGhostImageFrame({
    required this.packetId,
    required this.fromId,
    required this.toId,
    required this.timestamp,
    required this.encryptedPayload,
    required this.signature,
  });

  Map<String, dynamic> toJson() => {
        'id': packetId,
        'fr': fromId,
        'to': toId,
        'ts': timestamp,
        'ct': encryptedPayload,
        'sig': signature,
      };

  static OnlineGhostImageFrame fromJson(Map<String, dynamic> j) =>
      OnlineGhostImageFrame(
        packetId: j['id'] as String,
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        timestamp: j['ts'] as int,
        encryptedPayload: j['ct'] as String,
        signature: (j['sig'] as String?) ?? '',
      );
}

/// Burn receipt frame: receiver notifies sender when ghost photo is destroyed.
class OnlineGhostBurnFrame {
  final String originalId; // packetId of the ghost image
  final String fromId;     // receiver's userId
  final String toId;       // sender's userId
  final bool viewed;       // true = seen, false = expired unseen
  final int timestamp;

  OnlineGhostBurnFrame({
    required this.originalId,
    required this.fromId,
    required this.toId,
    required this.viewed,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'oid': originalId,
        'fr': fromId,
        'to': toId,
        'vd': viewed,
        'ts': timestamp,
      };

  static OnlineGhostBurnFrame fromJson(Map<String, dynamic> j) =>
      OnlineGhostBurnFrame(
        originalId: j['oid'] as String,
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        viewed: (j['vd'] as bool?) ?? false,
        timestamp: j['ts'] as int,
      );
}

/// Delivery acknowledgement: signed by the receiver, contains no message text.
/// The sender verifies the signature to know the friend actually received the message.
class OnlineAckFrame {
  final String originalId; // packetId of the message being acknowledged
  final String fromId;
  final String toId;
  final int timestamp;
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
        'fr': fromId,
        'to': toId,
        'ts': timestamp,
        'sig': signature,
      };

  static OnlineAckFrame fromJson(Map<String, dynamic> j) => OnlineAckFrame(
        originalId: j['oid'] as String,
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        timestamp: j['ts'] as int,
        signature: j['sig'] as String,
      );
}

/// Real-time expression label frame. Carries only the expression name
/// (e.g. 'smiling'), encrypted with the shared AES-GCM key.
class OnlineExpressionFrame {
  final String fromId;
  final String toId;
  final int timestamp;
  final String encryptedPayload; // base64(AES-GCM({"expr": "smiling"}))

  OnlineExpressionFrame({
    required this.fromId,
    required this.toId,
    required this.timestamp,
    required this.encryptedPayload,
  });

  Map<String, dynamic> toJson() => {
        'fr': fromId,
        'to': toId,
        'ts': timestamp,
        'ct': encryptedPayload,
      };

  static OnlineExpressionFrame fromJson(Map<String, dynamic> j) => OnlineExpressionFrame(
        fromId: j['fr'] as String,
        toId: j['to'] as String,
        timestamp: j['ts'] as int,
        encryptedPayload: j['ct'] as String,
      );
}

// ─── Transport ────────────────────────────────────────────────────────────────

class OnlineTransport {
  static const _eventMessage = 'msg';
  static const _eventTyping = 'typ';
  static const _eventAck = 'ack';
  static const _eventVoice = 'voi';
  static const _eventExpression = 'expr';
  static const _eventGhostImage = 'ghost_img';
  static const _eventGhostBurn = 'ghost_burn';
  static const _eventPresenceJoin = 'pjoin';
  static const _eventPresenceLeave = 'pleave';
  static const _eventPresencePing = 'pping';

  // Friend is considered gone after this many seconds without a ping.
  static const _presenceTimeoutSec = 35;
  // How often we broadcast our own ping while in the chat.
  static const _pingIntervalSec = 20;

  final SupabaseClient _client;

  RealtimeChannel? _channel;
  bool _subscribed = false;
  String? _myId;
  String? _friendId;

  final _messages = StreamController<OnlineMessageFrame>.broadcast();
  final _typing = StreamController<OnlineTypingFrame>.broadcast();
  final _acks = StreamController<OnlineAckFrame>.broadcast();
  final _voice = StreamController<OnlineVoiceFrame>.broadcast();
  final _expressions = StreamController<OnlineExpressionFrame>.broadcast();
  final _ghostImages = StreamController<OnlineGhostImageFrame>.broadcast();
  final _ghostBurns = StreamController<OnlineGhostBurnFrame>.broadcast();
  final _presence = StreamController<bool>.broadcast();

  Timer? _pingTimer;
  Timer? _presenceTimeoutTimer;
  Future<void> _connectQueue = Future.value();
  int _connectionGeneration = 0;

  OnlineTransport({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  Stream<OnlineMessageFrame> get incomingMessages => _messages.stream;
  Stream<OnlineTypingFrame> get incomingTyping => _typing.stream;
  Stream<OnlineAckFrame> get incomingAcks => _acks.stream;
  Stream<OnlineVoiceFrame> get incomingVoice => _voice.stream;
  Stream<OnlineExpressionFrame> get incomingExpressions => _expressions.stream;
  Stream<OnlineGhostImageFrame> get incomingGhostImages => _ghostImages.stream;
  Stream<OnlineGhostBurnFrame> get incomingGhostBurns => _ghostBurns.stream;

  /// Emits true when the friend opens chat, false when they leave or time out.
  Stream<bool> get friendPresence => _presence.stream;

  bool get isConnected => _channel != null && _subscribed;

  Future<void> connect({
    required String myId,
    required String friendId,
  }) async {
    final task = _connectQueue.then((_) async {
      if (_channel != null && _myId == myId && _friendId == friendId) return;
      await disconnect();

      // Assign generation AFTER disconnect() so the bump from disconnect()
      // doesn't cause the guard below to abort the new connection.
      // A concurrent connect() call (impossible due to _connectQueue, but
      // guarded anyway) would increment _connectionGeneration further.
      final generation = ++_connectionGeneration;

      if (generation != _connectionGeneration) return;

      _myId = myId;
      _friendId = friendId;

      final topic = _topicFor(myId, friendId);
      final ch = _client.channel(topic);

      ch.onBroadcast(
        event: _eventMessage,
        callback: (payload) {
          if (generation != _connectionGeneration) return;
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
          if (generation != _connectionGeneration) return;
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
          if (generation != _connectionGeneration) return;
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

      ch.onBroadcast(
        event: _eventVoice,
        callback: (payload) {
          if (generation != _connectionGeneration) return;
          final inner = _unwrap(payload);
          try {
            final frame = OnlineVoiceFrame.fromJson(inner);
            if (frame.fromId == _myId) return;
            _voice.add(frame);
          } catch (e, st) {
            developer.log('Failed to decode online voice frame',
                name: 'OnlineTransport', error: e, stackTrace: st);
          }
        },
      );

      ch.onBroadcast(
        event: _eventExpression,
        callback: (payload) {
          if (generation != _connectionGeneration) return;
          final inner = _unwrap(payload);
          try {
            final frame = OnlineExpressionFrame.fromJson(inner);
            if (frame.fromId == _myId) return;
            _expressions.add(frame);
          } catch (e, st) {
            developer.log('Failed to decode online expression frame',
                name: 'OnlineTransport', error: e, stackTrace: st);
          }
        },
      );

      ch.onBroadcast(
        event: _eventGhostImage,
        callback: (payload) {
          if (generation != _connectionGeneration) return;
          final inner = _unwrap(payload);
          try {
            final frame = OnlineGhostImageFrame.fromJson(inner);
            if (frame.fromId == _myId) return;
            _ghostImages.add(frame);
          } catch (e, st) {
            developer.log('Failed to decode ghost image frame',
                name: 'OnlineTransport', error: e, stackTrace: st);
          }
        },
      );

      ch.onBroadcast(
        event: _eventGhostBurn,
        callback: (payload) {
          if (generation != _connectionGeneration) return;
          final inner = _unwrap(payload);
          try {
            final frame = OnlineGhostBurnFrame.fromJson(inner);
            if (frame.fromId == _myId) return;
            _ghostBurns.add(frame);
          } catch (e, st) {
            developer.log('Failed to decode ghost burn frame',
                name: 'OnlineTransport', error: e, stackTrace: st);
          }
        },
      );

      // ── Presence ──────────────────────────────────────────────────────────────
      void handleFriendPresence(Map<String, dynamic> payload) {
        if (generation != _connectionGeneration) return;
        final from = _unwrap(payload)['uid'] as String?;
        if (from == null || from == _myId) return;
        _presence.add(true);
        _resetPresenceTimeout();
      }

      ch.onBroadcast(event: _eventPresenceJoin, callback: handleFriendPresence);
      ch.onBroadcast(event: _eventPresencePing, callback: handleFriendPresence);
      ch.onBroadcast(
        event: _eventPresenceLeave,
        callback: (payload) {
          if (generation != _connectionGeneration) return;
          final from = _unwrap(payload)['uid'] as String?;
          if (from == null || from == _myId) return;
          _cancelPresenceTimeout();
          _presence.add(false);
        },
      );

      ch.subscribe((status, _) async {
        if (generation != _connectionGeneration) return;
        if (status == RealtimeSubscribeStatus.subscribed) {
          _subscribed = true;
          // Announce ourselves immediately so the friend's UI lights up.
          await _sendPresence(_eventPresenceJoin);
          // Then keep pinging on a regular interval.
          _pingTimer?.cancel();
          _pingTimer = Timer.periodic(
            const Duration(seconds: _pingIntervalSec),
            (_) => _sendPresence(_eventPresencePing),
          );
        } else if (status == RealtimeSubscribeStatus.channelError ||
                   status == RealtimeSubscribeStatus.timedOut) {
          _subscribed = false;
        }
      });
      _channel = ch;
    });

    _connectQueue = task.catchError((e, st) {
      developer.log('OnlineTransport connect task failed',
          name: 'OnlineTransport', error: e, stackTrace: st);
    });
    await task;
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
    } catch (e, st) {
      developer.log('sendPresence failed',
          name: 'OnlineTransport', error: e, stackTrace: st);
    }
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
    } catch (e, st) {
      developer.log('sendTyping failed',
          name: 'OnlineTransport', error: e, stackTrace: st);
    }
  }

  Future<void> sendVoice(OnlineVoiceFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventVoice,
        payload: frame.toJson(),
      );
    } catch (e) {
      // Voice frames are best-effort; log at finest level only.
      developer.log('sendVoice failed', name: 'OnlineTransport', error: e);
    }
  }

  Future<void> sendExpression(OnlineExpressionFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventExpression,
        payload: frame.toJson(),
      );
    } catch (e) {
      developer.log('sendExpression failed', name: 'OnlineTransport', error: e);
    }
  }

  Future<void> sendAck(OnlineAckFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventAck,
        payload: frame.toJson(),
      );
    } catch (e, st) {
      developer.log('sendAck failed',
          name: 'OnlineTransport', error: e, stackTrace: st);
    }
  }

  Future<void> sendGhostImage(OnlineGhostImageFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventGhostImage,
        payload: frame.toJson(),
      );
    } catch (e) {
      developer.log('sendGhostImage failed', name: 'OnlineTransport', error: e);
    }
  }

  Future<void> sendGhostBurn(OnlineGhostBurnFrame frame) async {
    final ch = _channel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: _eventGhostBurn,
        payload: frame.toJson(),
      );
    } catch (e) {
      developer.log('sendGhostBurn failed', name: 'OnlineTransport', error: e);
    }
  }

  Future<void> disconnect() async {
    _connectionGeneration++;
    _pingTimer?.cancel();
    _pingTimer = null;
    _cancelPresenceTimeout();

    // Tell the friend we're leaving before tearing down the channel.
    await _sendPresence(_eventPresenceLeave);

    final ch = _channel;
    _channel = null;
    _subscribed = false;
    _myId = null;
    _friendId = null;
    if (ch != null) {
      try {
        await _client.removeChannel(ch);
      } catch (e, st) {
        developer.log(
          'removeChannel failed during disconnect',
          name: 'OnlineTransport',
          error: e,
          stackTrace: st,
        );
      }
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _messages.close();
    await _typing.close();
    await _acks.close();
    await _voice.close();
    await _presence.close();
    await _expressions.close();
    await _ghostImages.close();
    await _ghostBurns.close();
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
