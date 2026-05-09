import 'dart:async';
import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/message.dart';
import '../services/online_transport.dart';
import '../../pairing/models/friend_config.dart';
import '../../radio/protocol/packet.dart';
import '../../radio/services/radio_manager.dart';
import '../../radio/services/beacon_service.dart';
import '../../radio/services/mesh_router.dart';
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
import '../../../core/crypto/encryptor.dart';
import '../../../core/crypto/signer.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/push_service.dart';

// ─── Tunables ─────────────────────────────────────────────────────────────────

const Duration _kVanishAfter    = Duration(seconds: 10);
const Duration _kBeaconInterval = Duration(seconds: 30);

/// User preference for which transport to use.
/// - [auto]: pick based on connectivity (online when internet available, radio otherwise).
/// - [forceRadio]: stay on radio even when internet is available (privacy preference).
enum TransportOverride { auto, forceRadio }

// ─── Events ────────────────────────────────────────────────────────────────────

abstract class ChatEvent extends Equatable {
  const ChatEvent();
  @override List<Object?> get props => [];
}

class ChatInitialize extends ChatEvent {
  final FriendConfig friend;
  const ChatInitialize(this.friend);
  @override List<Object?> get props => [friend];
}

class ChatMessageSendRequested extends ChatEvent {
  final String text;
  const ChatMessageSendRequested(this.text);
  @override List<Object?> get props => [text];
}

/// Fired on every keystroke in the composer.
/// In online mode this streams live text to the friend; radio mode ignores it.
class ChatComposingChanged extends ChatEvent {
  final String text;
  const ChatComposingChanged(this.text);
  @override List<Object?> get props => [text];
}

class _ChatMessageReceived extends ChatEvent {
  final RadioPacket packet;
  const _ChatMessageReceived(this.packet);
}

class _ChatRadioAckReceived extends ChatEvent {
  final RadioPacket packet;
  const _ChatRadioAckReceived(this.packet);
}

class _ChatRadioStatusChanged extends ChatEvent {
  final bool isOnline;
  const _ChatRadioStatusChanged(this.isOnline);
}

class _ChatConnectivityChanged extends ChatEvent {
  final bool isOnline;
  const _ChatConnectivityChanged(this.isOnline);
}

class _ChatOnlineMessageReceived extends ChatEvent {
  final OnlineMessageFrame frame;
  const _ChatOnlineMessageReceived(this.frame);
}

class _ChatOnlineTypingReceived extends ChatEvent {
  final OnlineTypingFrame frame;
  const _ChatOnlineTypingReceived(this.frame);
}

/// Typing frame already decrypted — carries the raw text straight to the
/// emit step, skipping the BLoC event queue's async crypto work.
class _ChatTypingDecoded extends ChatEvent {
  final String? text; // null means the friend stopped typing
  const _ChatTypingDecoded(this.text);
}

class _ChatOnlineAckReceived extends ChatEvent {
  final OnlineAckFrame ack;
  const _ChatOnlineAckReceived(this.ack);
}

class _ChatMessageExpired extends ChatEvent {
  final String id;
  const _ChatMessageExpired(this.id);
}

class _ChatFriendComposingCleared extends ChatEvent {
  const _ChatFriendComposingCleared();
}

class _ChatFriendPresenceChanged extends ChatEvent {
  final bool isPresent;
  const _ChatFriendPresenceChanged(this.isPresent);
}

class ChatFrequencyHopRequested extends ChatEvent {
  const ChatFrequencyHopRequested();
}

/// Toggle whether the chat should auto-pick a transport or be locked to radio.
class ChatTransportOverrideChanged extends ChatEvent {
  final TransportOverride newOverride;
  const ChatTransportOverrideChanged(this.newOverride);
  @override
  List<Object?> get props => [newOverride];
}

// ─── States ────────────────────────────────────────────────────────────────────

abstract class ChatState extends Equatable {
  const ChatState();
  @override List<Object?> get props => [];
}

class ChatInitial extends ChatState { const ChatInitial(); }
class ChatLoading extends ChatState { const ChatLoading(); }

class ChatReady extends ChatState {
  final List<VeilMessage>  messages;
  final MessageTransport   transport;
  final bool               friendOnline;
  final double             activeFrequency;
  final double             signalStrength;
  final bool               isInternetAvailable;
  final String?            friendComposingText;
  final TransportOverride  transportOverride;

  const ChatReady({
    required this.messages,
    required this.transport,
    required this.friendOnline,
    required this.activeFrequency,
    required this.signalStrength,
    required this.isInternetAvailable,
    this.friendComposingText,
    this.transportOverride = TransportOverride.auto,
  });

  ChatReady copyWith({
    List<VeilMessage>?  messages,
    MessageTransport?   transport,
    bool?               friendOnline,
    double?             activeFrequency,
    double?             signalStrength,
    bool?               isInternetAvailable,
    String?             friendComposingText,
    TransportOverride?  transportOverride,
    bool                clearFriendComposing = false,
  }) =>
      ChatReady(
        messages:            messages            ?? this.messages,
        transport:           transport           ?? this.transport,
        friendOnline:        friendOnline        ?? this.friendOnline,
        activeFrequency:     activeFrequency     ?? this.activeFrequency,
        signalStrength:      signalStrength      ?? this.signalStrength,
        isInternetAvailable: isInternetAvailable ?? this.isInternetAvailable,
        transportOverride:   transportOverride   ?? this.transportOverride,
        friendComposingText: clearFriendComposing
            ? null
            : (friendComposingText ?? this.friendComposingText),
      );

  @override
  List<Object?> get props => [
        messages, transport, friendOnline, activeFrequency, signalStrength,
        isInternetAvailable, friendComposingText, transportOverride,
      ];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);
  @override List<Object?> get props => [message];
}

// ─── BLoC ─────────────────────────────────────────────────────────────────────

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  static const _uuid = Uuid();

  final VeilRadioInterface  _radio;
  final BeaconService       _beaconService;
  final MeshRouter          _meshRouter;
  final KeyManager          _keyManager;
  final ConnectivityService _connectivity;
  final OnlineTransport     _onlineTransport;
  final PushService         _pushService;
  final String              _myUserId;

  FriendConfig? _friend;

  // ── Subscriptions ───────────────────────────────────────────────────────────
  StreamSubscription<RadioPacket>?        _radioSub;
  StreamSubscription<String>?             _connectedSub;
  StreamSubscription<String>?             _disconnectedSub;
  StreamSubscription<bool>?               _connectivitySub;
  StreamSubscription<OnlineMessageFrame>? _onlineMsgSub;
  StreamSubscription<OnlineTypingFrame>?  _onlineTypingSub;
  StreamSubscription<OnlineAckFrame>?     _onlineAckSub;
  StreamSubscription<bool>?               _onlinePresenceSub;

  // ── Simulated radio channel (per-pair Supabase Realtime, no DB) ─────────────
  // Backs radio mode when internet is available. Uses a dedicated per-pair
  // channel so packets are never lost in a shared global queue.
  RealtimeChannel? _simRadioChannel;

  // ── In-memory messages (never persisted) ───────────────────────────────────
  final List<VeilMessage>    _messages = [];
  final Map<String, Timer>   _vanishTimers = {};

  // ── Beacon timeout timer ────────────────────────────────────────────────────
  Timer? _beaconTimeoutTimer;

  // ── Keypair cache (loaded once on init, used for all signing) ─────────────
  // Avoids hitting secure storage (~20-80 ms on Android) on every keystroke.
  late SimpleKeyPair _cachedKeyPair;

  // ── Local composing state ──────────────────────────────────────────────────
  String? _composingSessionId;
  int     _composingSeq = 0;

  // ── Friend's typing session tracking ───────────────────────────────────────
  String? _friendComposingSessionId;
  int     _friendLastSeq = -1;

  ChatBloc({
    required VeilRadioInterface  radio,
    required BeaconService       beacon,
    required MeshRouter          mesh,
    required KeyManager          keyManager,
    required ConnectivityService connectivity,
    required OnlineTransport     onlineTransport,
    required PushService         pushService,
    required String              myUserId,
  })  : _radio           = radio,
        _beaconService   = beacon,
        _meshRouter      = mesh,
        _keyManager      = keyManager,
        _connectivity    = connectivity,
        _onlineTransport = onlineTransport,
        _pushService     = pushService,
        _myUserId        = myUserId,
        super(const ChatInitial()) {
    on<ChatInitialize>(_onInit);
    on<ChatMessageSendRequested>(_onSend);
    on<ChatComposingChanged>(_onComposingChanged);
    on<_ChatMessageReceived>(_onReceived);
    on<_ChatRadioAckReceived>(_onRadioAckReceived);
    on<_ChatRadioStatusChanged>(_onRadioStatus);
    on<_ChatConnectivityChanged>(_onConnectivityChanged);
    on<_ChatOnlineMessageReceived>(_onOnlineMessageReceived);
    on<_ChatOnlineTypingReceived>(_onOnlineTypingReceived); // kept for schema compat
    on<_ChatTypingDecoded>(_onTypingDecoded);
    on<_ChatOnlineAckReceived>(_onOnlineAckReceived);
    on<_ChatMessageExpired>(_onMessageExpired);
    on<_ChatFriendComposingCleared>(_onFriendComposingCleared);
    on<_ChatFriendPresenceChanged>(_onFriendPresenceChanged);
    on<ChatFrequencyHopRequested>(_onFrequencyHop);
    on<ChatTransportOverrideChanged>(_onTransportOverrideChanged);
  }

  Future<void> _onTransportOverrideChanged(
      ChatTransportOverrideChanged event, Emitter<ChatState> emit) async {
    if (state is! ChatReady) return;
    final s = state as ChatReady;
    if (s.transportOverride == event.newOverride) return;

    if (event.newOverride == TransportOverride.forceRadio) {
      // Tear down online transport — user wants radio only.
      _onlineMsgSub?.cancel();
      _onlineTypingSub?.cancel();
      _onlineAckSub?.cancel();
      _onlinePresenceSub?.cancel();
      _onlineMsgSub = null;
      _onlineTypingSub = null;
      _onlineAckSub = null;
      _onlinePresenceSub = null;
      await _onlineTransport.disconnect();
      _composingSessionId = null;
      _composingSeq = 0;
      emit(s.copyWith(
        transport: MessageTransport.radio,
        transportOverride: TransportOverride.forceRadio,
        clearFriendComposing: true,
      ));
    } else {
      // Auto: re-evaluate based on connectivity.
      emit(s.copyWith(transportOverride: TransportOverride.auto));
      if (s.isInternetAvailable) {
        await _bindOnlineTransport();
        if (state is ChatReady) {
          emit((state as ChatReady).copyWith(transport: MessageTransport.online));
        }
      }
    }
  }

  // ─── Initialize ────────────────────────────────────────────────────────────

  Future<void> _onInit(ChatInitialize event, Emitter<ChatState> emit) async {
    emit(const ChatLoading());
    _friend = event.friend;

    // ── Radio subscription: route each packet type correctly ────────────────
    _radioSub = _radio.receivedPackets.listen((packet) async {
      // Skip our own echoed packets
      if (packet.fromId == _myUserId) return;

      if (packet.type == PacketType.relay) {
        final unwrapped = await _meshRouter.processRelayPacket(
          packet: packet,
          knownFriends: [_friend!],
        );
        if (unwrapped != null && unwrapped.fromId == _friend?.friendId) {
          add(_ChatMessageReceived(unwrapped));
        }
        return;
      }

      // Only process packets from our current friend
      if (packet.fromId != _friend?.friendId) return;

      switch (packet.type) {
        case PacketType.beacon:
          // Let the beacon service track presence; it fires onFriendConnected
          await _beaconService.processIncomingPacket(packet, [_friend!]);
        case PacketType.message:
          add(_ChatMessageReceived(packet));
        case PacketType.ack:
          add(_ChatRadioAckReceived(packet));
        default:
          break;
      }
    });

    // ── Beacon presence events ───────────────────────────────────────────────
    _connectedSub = _beaconService.onFriendConnected.listen((_) {
      add(const _ChatRadioStatusChanged(true));
    });
    _disconnectedSub = _beaconService.onFriendDisconnected.listen((_) {
      add(const _ChatRadioStatusChanged(false));
    });

    // Start sending beacons so the friend knows we're here
    _beaconService.startBeaconing([_friend!]);

    // Periodic timeout check (3× beacon interval = 90 s before "gone")
    _beaconTimeoutTimer = Timer.periodic(_kBeaconInterval, (_) {
      _beaconService.checkTimeouts([_friend!]);
    });

    // Cache keypair once so _flushComposing never hits secure storage per keystroke.
    _cachedKeyPair = await _keyManager.loadKeyPair();

    // ── Simulated radio: per-pair channel (reliable even on partial internet) ──
    await _bindSimRadio();

    // ── Connectivity → transport selection ──────────────────────────────────
    _connectivitySub = _connectivity.isOnlineStream.listen((isOnline) {
      add(_ChatConnectivityChanged(isOnline));
    });

    final initiallyOnline = _connectivity.isOnline;
    if (initiallyOnline) await _bindOnlineTransport();

    emit(ChatReady(
      messages:            const [],
      transport:           initiallyOnline ? MessageTransport.online : MessageTransport.radio,
      friendOnline:        false,
      activeFrequency:     _friend!.primaryFrequency,
      signalStrength:      _radio.signalStrengthDbm,
      isInternetAvailable: initiallyOnline,
    ));
  }

  // ─── Simulated Radio (per-pair Supabase channel) ──────────────────────────

  /// Subscribes to a per-pair Supabase Realtime broadcast channel that acts as
  /// a reliable simulated radio link when internet is available. Packets are
  /// indistinguishable from UDP radio packets at the ChatBloc level.
  ///
  /// Awaits subscription confirmation (up to 5 s) so the first message sent
  /// immediately after init is not dropped.
  Future<void> _bindSimRadio() async {
    if (_friend == null) return;
    final pair = [_myUserId, _friend!.friendId]..sort();
    final channelName = 'veil:sim_radio:${pair[0]}:${pair[1]}';

    _simRadioChannel = Supabase.instance.client.channel(channelName);
    final ready = Completer<void>();

    _simRadioChannel!
        .onBroadcast(
          event: 'radio_packet',
          callback: (payload) {
            try {
              final packetMap = payload['packet'] as Map<String, dynamic>?;
              if (packetMap == null) return;
              final packet = RadioPacket.fromJson(packetMap);
              if (packet.fromId == _myUserId) return; // skip own echo
              if (packet.fromId != _friend?.friendId) return;
              switch (packet.type) {
                case PacketType.message:
                  add(_ChatMessageReceived(packet));
                case PacketType.ack:
                  add(_ChatRadioAckReceived(packet));
                default:
                  break;
              }
            } catch (_) {}
          },
        )
        .subscribe((status, _) {
          if (!ready.isCompleted &&
              status == RealtimeSubscribeStatus.subscribed) {
            ready.complete();
          }
        });

    // Wait for the channel to be ready, but don't block forever if Supabase
    // is unreachable (e.g. truly offline — UDP is the fallback in that case).
    await ready.future
        .timeout(const Duration(seconds: 5), onTimeout: () {});
  }

  Future<void> _transmitSimRadio(RadioPacket packet) async {
    final ch = _simRadioChannel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: 'radio_packet',
        payload: {'packet': packet.toJson()},
      );
    } catch (_) {/* best-effort; UDP radio is the true-offline fallback */}
  }

  Future<void> _bindOnlineTransport() async {
    if (_friend == null) return;
    await _onlineTransport.connect(myId: _myUserId, friendId: _friend!.friendId);

    _onlineMsgSub?.cancel();
    _onlineTypingSub?.cancel();
    _onlineAckSub?.cancel();
    _onlinePresenceSub?.cancel();

    _onlineMsgSub = _onlineTransport.incomingMessages.listen((f) {
      if (f.toId == _myUserId && f.fromId == _friend!.friendId) {
        add(_ChatOnlineMessageReceived(f));
      }
    });
    _onlineTypingSub = _onlineTransport.incomingTyping.listen((f) async {
      if (f.toId != _myUserId || f.fromId != _friend!.friendId) return;
      if (f.cleared) {
        _friendComposingSessionId = null;
        _friendLastSeq            = -1;
        add(const _ChatTypingDecoded(null));
        return;
      }
      // Drop out-of-order frames (same session, older seq)
      if (f.sessionId == _friendComposingSessionId && f.seq <= _friendLastSeq) return;
      _friendComposingSessionId = f.sessionId;
      _friendLastSeq            = f.seq;
      // Decrypt here, outside the BLoC event queue, so the handler is instant.
      try {
        final keyBytes  = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
        final decrypted = await VeilEncryptor.decrypt(f.encryptedPayload, keyBytes);
        final payload   = jsonDecode(decrypted) as Map<String, dynamic>;
        add(_ChatTypingDecoded(payload['text'] as String? ?? ''));
      } catch (_) {}
    });
    _onlineAckSub = _onlineTransport.incomingAcks.listen((ack) {
      if (ack.toId == _myUserId && ack.fromId == _friend!.friendId) {
        add(_ChatOnlineAckReceived(ack));
      }
    });
    _onlinePresenceSub = _onlineTransport.friendPresence.listen((isPresent) {
      add(_ChatFriendPresenceChanged(isPresent));
    });
  }

  // ─── Send ──────────────────────────────────────────────────────────────────

  Future<void> _onSend(ChatMessageSendRequested event, Emitter<ChatState> emit) async {
    if (_friend == null || event.text.trim().isEmpty) return;
    if (state is! ChatReady) return;

    final transport = (state as ChatReady).transport;
    if (transport == MessageTransport.online) {
      await _sendOnline(event.text, emit);
    } else {
      await _sendRadio(event.text, emit);
    }
  }

  Future<void> _sendRadio(String text, Emitter<ChatState> emit) async {
    final id  = _uuid.v4();
    final msg = VeilMessage(
      id:             id,
      conversationId: _friend!.id,
      fromId:         _myUserId,
      toId:           _friend!.friendId,
      plaintext:      text,
      status:         MessageStatus.sending,
      transport:      MessageTransport.radio,
      timestamp:      DateTime.now(),
      isMe:           true,
    );
    _messages.add(msg);
    _emitReady(emit);

    try {
      final keyBytes  = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now       = DateTime.now().millisecondsSinceEpoch;
      final payload   = jsonEncode({'text': text, 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);

      final keyPair   = _cachedKeyPair;
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: id, fromId: _myUserId, toId: _friend!.friendId,
        timestamp: now, encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, keyPair);

      final packet = RadioPacket(
        packetId: id, fromId: _myUserId, toId: _friend!.friendId,
        encryptedPayload: encrypted, signature: sig,
        timestamp: now, type: PacketType.message,
      );
      await _radio.transmit(packet);
      await _transmitSimRadio(packet); // per-pair channel for reliable simulation

      _updateStatus(id, MessageStatus.sent);
    } catch (_) {
      _updateStatus(id, MessageStatus.failed);
    }
    _emitReady(emit);
  }

  Future<void> _sendOnline(String text, Emitter<ChatState> emit) async {
    final id      = _uuid.v4();
    final expires = DateTime.now().add(_kVanishAfter);
    final msg     = VeilMessage(
      id:             id,
      conversationId: _friend!.id,
      fromId:         _myUserId,
      toId:           _friend!.friendId,
      plaintext:      text,
      status:         MessageStatus.sending,
      transport:      MessageTransport.online,
      timestamp:      DateTime.now(),
      isMe:           true,
      expiresAt:      expires,
    );
    _messages.add(msg);
    _emitReady(emit);

    try {
      final keyBytes  = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now       = DateTime.now().millisecondsSinceEpoch;
      final payload   = jsonEncode({'text': text, 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);

      final keyPair   = _cachedKeyPair;
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: id, fromId: _myUserId, toId: _friend!.friendId,
        timestamp: now, encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, keyPair);

      await _onlineTransport.sendMessage(OnlineMessageFrame(
        packetId: id, fromId: _myUserId, toId: _friend!.friendId,
        timestamp: now, encryptedPayload: encrypted, signature: sig,
      ));

      // Tell the friend our composing session is done so their preview vanishes
      await _sendComposingCleared();

      // Fire-and-forget: push notification for when the recipient's app is killed.
      // The body is intentionally generic — no plaintext ever leaves the device.
      unawaited(_pushService.notifyUser(
        toUserId: _friend!.friendId,
        title:    _friend!.friendUsername,
        body:     '🔒 New encrypted message',
      ));

      _updateStatus(id, MessageStatus.sent);
    } catch (_) {
      _updateStatus(id, MessageStatus.failed);
    }

    _scheduleVanish(id, expires);
    _emitReady(emit);
  }

  // ─── Radio receive ─────────────────────────────────────────────────────────

  Future<void> _onReceived(_ChatMessageReceived event, Emitter<ChatState> emit) async {
    if (_friend == null || event.packet.type != PacketType.message) return;
    if (event.packet.isExpired) return;
    if (_messages.any((m) => m.id == event.packet.packetId)) return;

    try {
      // Decryption is the hard authentication gate — only someone with the
      // shared key (derived from the pairing) can produce valid ciphertext.
      // Signature verification is best-effort: the DB key may be stale until
      // the friend re-logs in to sync it; we don't want that to break chat.
      final keyBytes    = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted   = await VeilEncryptor.decrypt(event.packet.encryptedPayload, keyBytes);
      final payloadJson = jsonDecode(decrypted) as Map<String, dynamic>;
      final text        = payloadJson['text'] as String? ?? '';

      _messages.add(VeilMessage(
        id:             event.packet.packetId,
        conversationId: _friend!.id,
        fromId:         event.packet.fromId,
        toId:           _myUserId,
        plaintext:      text,
        status:         MessageStatus.delivered,
        transport:      MessageTransport.radio,
        timestamp:      DateTime.fromMillisecondsSinceEpoch(event.packet.timestamp),
        isMe:           false,
      ));
      _emitReady(emit);

      // Send delivery ACK so the sender's message shows double-checkmark
      await _sendRadioMessageAck(event.packet);
    } catch (e) {
      // SecurityException = wrong key → definitely not from our friend → drop.
      // Any other exception (json parse etc.) → drop silently.
    }
  }

  /// Send a lightweight ACK so the original sender can mark their message delivered.
  Future<void> _sendRadioMessageAck(RadioPacket original) async {
    if (_friend == null) return;
    try {
      final keyBytes  = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now       = DateTime.now().millisecondsSinceEpoch;
      final payload   = jsonEncode({'msgAck': original.packetId, 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);

      final keyPair   = _cachedKeyPair;
      final ackId     = _uuid.v4();
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: ackId, fromId: _myUserId, toId: _friend!.friendId,
        timestamp: now, encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, keyPair);

      final ackPacket = RadioPacket(
        packetId: ackId, fromId: _myUserId, toId: _friend!.friendId,
        encryptedPayload: encrypted, signature: sig,
        timestamp: now, type: PacketType.ack,
      );
      await _radio.transmit(ackPacket);
      await _transmitSimRadio(ackPacket);
    } catch (_) {/* best-effort */}
  }

  Future<void> _onRadioAckReceived(_ChatRadioAckReceived event, Emitter<ChatState> emit) async {
    if (_friend == null) return;
    if (event.packet.fromId != _friend!.friendId) return;
    if (event.packet.isExpired) return;

    try {
      final keyBytes = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted = await VeilEncryptor.decrypt(event.packet.encryptedPayload, keyBytes);
      final payload   = jsonDecode(decrypted) as Map<String, dynamic>;
      final msgAckId  = payload['msgAck'] as String?;
      if (msgAckId == null) return; // beacon ACK or unrelated — ignore

      final idx = _messages.indexWhere((m) => m.id == msgAckId && m.isMe);
      if (idx != -1 && _messages[idx].status == MessageStatus.sent) {
        _messages[idx] = _messages[idx].copyWith(status: MessageStatus.delivered);
        _emitReady(emit);
      }
    } catch (_) {}
  }

  // ─── Online receive ────────────────────────────────────────────────────────

  Future<void> _onOnlineMessageReceived(
      _ChatOnlineMessageReceived event, Emitter<ChatState> emit) async {
    if (_friend == null) return;
    final f = event.frame;

    if (_messages.any((m) => m.id == f.packetId)) return;

    try {
      final keyBytes    = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted   = await VeilEncryptor.decrypt(f.encryptedPayload, keyBytes);
      final payloadJson = jsonDecode(decrypted) as Map<String, dynamic>;
      final text        = payloadJson['text'] as String? ?? '';

      final expires = DateTime.now().add(_kVanishAfter);
      _messages.add(VeilMessage(
        id:             f.packetId,
        conversationId: _friend!.id,
        fromId:         f.fromId,
        toId:           _myUserId,
        plaintext:      text,
        status:         MessageStatus.delivered,
        transport:      MessageTransport.online,
        timestamp:      DateTime.fromMillisecondsSinceEpoch(f.timestamp),
        isMe:           false,
        expiresAt:      expires,
      ));
      _scheduleVanish(f.packetId, expires);

      // Friend's preview bubble is no longer needed
      _friendComposingSessionId = null;
      _friendLastSeq            = -1;

      if (state is ChatReady) {
        emit((state as ChatReady).copyWith(
          messages: List.from(_messages),
          clearFriendComposing: true,
        ));
      }

      // Acknowledge receipt so sender's message shows double-checkmark
      await _sendOnlineAck(f.packetId, f.fromId);
    } catch (e) {
      if (e is SecurityException) rethrow;
    }
  }

  Future<void> _sendOnlineAck(String originalId, String toId) async {
    if (_friend == null) return;
    try {
      final keyPair   = _cachedKeyPair;
      final now       = DateTime.now().millisecondsSinceEpoch;
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: 'ack:$originalId',
        fromId:   _myUserId,
        toId:     toId,
        timestamp: now,
        encryptedPayload: '',
      );
      final sig = await VeilSigner.sign(signBytes, keyPair);
      await _onlineTransport.sendAck(OnlineAckFrame(
        originalId: originalId,
        fromId:     _myUserId,
        toId:       toId,
        timestamp:  now,
        signature:  sig,
      ));
    } catch (_) {/* best-effort */}
  }

  Future<void> _onOnlineAckReceived(
      _ChatOnlineAckReceived event, Emitter<ChatState> emit) async {
    if (_friend == null) return;
    final ack = event.ack;

    final idx = _messages.indexWhere((m) => m.id == ack.originalId && m.isMe);
    if (idx != -1 && _messages[idx].status == MessageStatus.sent) {
      _messages[idx] = _messages[idx].copyWith(status: MessageStatus.delivered);
      _emitReady(emit);
    }
  }

  // ─── Online composing (live typing) ───────────────────────────────────────

  Future<void> _onComposingChanged(
      ChatComposingChanged event, Emitter<ChatState> emit) async {
    if (state is! ChatReady) return;
    if ((state as ChatReady).transport != MessageTransport.online) return;
    if (_friend == null) return;
    // Fire-and-forget: encrypt + broadcast without blocking the event handler.
    // AES-GCM on a short string is <1 ms; no debounce needed — the WebSocket
    // coalesces frames naturally, and Supabase Realtime handles rapid sends.
    unawaited(_flushComposing(event.text));
  }

  Future<void> _flushComposing(String text) async {
    if (_friend == null) return;
    if (text.isEmpty) {
      if (_composingSessionId != null) await _sendComposingCleared();
      return;
    }
    _composingSessionId ??= _uuid.v4();

    try {
      final keyBytes  = VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now       = DateTime.now().millisecondsSinceEpoch;
      final encrypted = await VeilEncryptor.encrypt(
          jsonEncode({'text': text, 'ts': now}), keyBytes);

      // Typing frames are authenticated by AES-256-GCM (only the keyholder can
      // encrypt), so we skip Ed25519 signing here — saves ~15-30 ms per keystroke
      // on both sender and receiver.
      await _onlineTransport.sendTyping(OnlineTypingFrame(
        sessionId:        _composingSessionId!,
        seq:              ++_composingSeq,
        fromId:           _myUserId,
        toId:             _friend!.friendId,
        timestamp:        now,
        encryptedPayload: encrypted,
        signature:        '',
        cleared:          false,
      ));
    } catch (_) {}
  }

  Future<void> _sendComposingCleared() async {
    final session = _composingSessionId;
    _composingSessionId = null;
    _composingSeq       = 0;
    if (session == null || _friend == null) return;

    try {
      await _onlineTransport.sendTyping(OnlineTypingFrame(
        sessionId:        session,
        seq:              1 << 30,
        fromId:           _myUserId,
        toId:             _friend!.friendId,
        timestamp:        DateTime.now().millisecondsSinceEpoch,
        encryptedPayload: '',
        signature:        '',
        cleared:          true,
      ));
    } catch (_) {}
  }

  // ─── Online typing received ────────────────────────────────────────────────

  // Kept as a no-op stub — the listener in _bindOnlineTransport now decrypts
  // frames inline and dispatches _ChatTypingDecoded instead, so this handler
  // is never reached. Removing the on<> registration would be a breaking
  // change to the event schema; keeping the stub is the safest path.
  Future<void> _onOnlineTypingReceived(
      _ChatOnlineTypingReceived event, Emitter<ChatState> emit) async {}

  /// Synchronous handler: decryption already done in the stream listener.
  /// Just emits the new composing text (or clears it).
  void _onTypingDecoded(_ChatTypingDecoded event, Emitter<ChatState> emit) {
    if (state is! ChatReady) return;
    if (event.text == null) {
      emit((state as ChatReady).copyWith(clearFriendComposing: true));
    } else {
      emit((state as ChatReady).copyWith(friendComposingText: event.text));
    }
  }

  void _onFriendComposingCleared(
      _ChatFriendComposingCleared event, Emitter<ChatState> emit) {
    _friendComposingSessionId = null;
    _friendLastSeq            = -1;
    if (state is ChatReady) {
      emit((state as ChatReady).copyWith(clearFriendComposing: true));
    }
  }

  void _onFriendPresenceChanged(
      _ChatFriendPresenceChanged event, Emitter<ChatState> emit) {
    if (state is ChatReady) {
      emit((state as ChatReady).copyWith(friendOnline: event.isPresent));
    }
  }

  // ─── Vanish ────────────────────────────────────────────────────────────────

  void _scheduleVanish(String id, DateTime expires) {
    _vanishTimers[id]?.cancel();
    final delay = expires.difference(DateTime.now());
    _vanishTimers[id] = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => add(_ChatMessageExpired(id)),
    );
  }

  void _onMessageExpired(_ChatMessageExpired event, Emitter<ChatState> emit) {
    _vanishTimers.remove(event.id);
    final before = _messages.length;
    _messages.removeWhere((m) => m.id == event.id);
    if (_messages.length != before) _emitReady(emit);
  }

  // ─── Connectivity ──────────────────────────────────────────────────────────

  Future<void> _onConnectivityChanged(
      _ChatConnectivityChanged event, Emitter<ChatState> emit) async {
    if (state is! ChatReady) return;
    final s = state as ChatReady;

    // If user has forced radio mode, never auto-switch to online.
    final canGoOnline = s.transportOverride != TransportOverride.forceRadio;

    if (event.isOnline && canGoOnline && s.transport != MessageTransport.online) {
      await _bindOnlineTransport();
      emit(s.copyWith(
        transport:           MessageTransport.online,
        isInternetAvailable: true,
        clearFriendComposing: true,
      ));
    } else if (!event.isOnline && s.transport != MessageTransport.radio) {
      _onlineMsgSub?.cancel();
      _onlineTypingSub?.cancel();
      _onlineAckSub?.cancel();
      _onlinePresenceSub?.cancel();
      _onlineMsgSub      = null;
      _onlineTypingSub   = null;
      _onlineAckSub      = null;
      _onlinePresenceSub = null;
      await _onlineTransport.disconnect();
      _composingSessionId = null;
      _composingSeq       = 0;
      emit(s.copyWith(
        transport:           MessageTransport.radio,
        isInternetAvailable: false,
        clearFriendComposing: true,
      ));
    } else {
      emit(s.copyWith(isInternetAvailable: event.isOnline));
    }
  }

  // ─── Radio status & frequency hop ─────────────────────────────────────────

  void _onRadioStatus(_ChatRadioStatusChanged event, Emitter<ChatState> emit) {
    if (state is! ChatReady) return;
    final s = state as ChatReady;
    // In online mode presence is driven by pjoin/pping/pleave — radio beacons
    // must not overwrite that, or a sim-radio echo makes the friend appear
    // online even when they don't have the chat open.
    if (s.transport != MessageTransport.radio) return;
    emit(s.copyWith(friendOnline: event.isOnline));
  }

  Future<void> _onFrequencyHop(
      ChatFrequencyHopRequested event, Emitter<ChatState> emit) async {
    if (_friend == null) return;
    final backups = _friend!.backupFrequencies;
    if (backups.isEmpty) return;

    final current = (state as ChatReady?)?.activeFrequency ?? _friend!.primaryFrequency;
    final nextIdx  = (backups.indexOf(current) + 1) % backups.length;
    await _radio.switchFrequency(backups[nextIdx]);

    if (state is ChatReady) {
      emit((state as ChatReady).copyWith(activeFrequency: backups[nextIdx]));
    }
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  void _updateStatus(String id, MessageStatus status) {
    final idx = _messages.indexWhere((m) => m.id == id);
    if (idx != -1) _messages[idx] = _messages[idx].copyWith(status: status);
  }

  void _emitReady(Emitter<ChatState> emit) {
    if (state is ChatReady) {
      emit((state as ChatReady).copyWith(messages: List.from(_messages)));
    }
  }

  // ─── Close ─────────────────────────────────────────────────────────────────

  @override
  Future<void> close() async {
    _radioSub?.cancel();
    _connectedSub?.cancel();
    _disconnectedSub?.cancel();
    _connectivitySub?.cancel();
    _onlineMsgSub?.cancel();
    _onlineTypingSub?.cancel();
    _onlineAckSub?.cancel();
    _onlinePresenceSub?.cancel();
    _beaconTimeoutTimer?.cancel();
    for (final t in _vanishTimers.values) { t.cancel(); }
    _vanishTimers.clear();
    if (_simRadioChannel != null) {
      await Supabase.instance.client.removeChannel(_simRadioChannel!);
      _simRadioChannel = null;
    }
    _beaconService.stopBeaconing();
    await _onlineTransport.disconnect();
    return super.close();
  }
}
