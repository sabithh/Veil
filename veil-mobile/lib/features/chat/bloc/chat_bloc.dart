import 'dart:developer' as developer;
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart' show SimpleKeyPair;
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
import '../../voice/protocol/voice_envelope.dart';
import '../../voice/services/voice_service.dart';
import '../../voice/bloc/voice_bloc.dart';
import '../../expression/bloc/expression_bloc.dart';
import '../../expression/models/expression_model.dart';
import '../../expression/services/expression_service.dart';
import '../../../core/crypto/encryptor.dart';
import '../../../core/crypto/key_manager.dart';
import '../../../core/crypto/signer.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/push_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../main.dart' show globalScaffoldMessengerKey;
import 'package:flutter/material.dart' show Color, Colors, FontWeight, Icon, Icons, Row, SizedBox, SnackBar, SnackBarBehavior, Text, TextStyle, Expanded;



// ─── Tunables ─────────────────────────────────────────────────────────────────

const Duration _kVanishAfter = Duration(seconds: 10);
const Duration _kBeaconInterval = Duration(seconds: 30);

/// User preference for which transport to use.
/// - [auto]: pick based on connectivity (online when internet available, radio otherwise).
/// - [forceRadio]: stay on radio even when internet is available (privacy preference).
enum TransportOverride { auto, forceRadio }

// ─── Events ────────────────────────────────────────────────────────────────────

abstract class ChatEvent extends Equatable {
  const ChatEvent();
  @override
  List<Object?> get props => [];
}

class ChatInitialize extends ChatEvent {
  final FriendConfig friend;
  const ChatInitialize(this.friend);
  @override
  List<Object?> get props => [friend];
}

class ChatMessageSendRequested extends ChatEvent {
  final String text;
  const ChatMessageSendRequested(this.text);
  @override
  List<Object?> get props => [text];
}

/// Fired on every keystroke in the composer.
/// In online mode this streams live text to the friend; radio mode ignores it.
class ChatComposingChanged extends ChatEvent {
  final String text;
  const ChatComposingChanged(this.text);
  @override
  List<Object?> get props => [text];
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

/// User tapped "ping friend" while the friend is offline.
/// Sends an FCM push that arrives even when the friend's app is killed.
class ChatPingFriendRequested extends ChatEvent {
  const ChatPingFriendRequested();
}

/// User tapped a failed message bubble to retry sending it.
class ChatMessageRetryRequested extends ChatEvent {
  final String messageId;
  const ChatMessageRetryRequested(this.messageId);
  @override
  List<Object?> get props => [messageId];
}

/// User captured a photo and wants to send it as a Ghost Photo.
class ChatGhostPhotoSendRequested extends ChatEvent {
  final Uint8List photoBytes;
  const ChatGhostPhotoSendRequested(this.photoBytes);
  @override
  List<Object?> get props => [photoBytes];
}

/// Internal: ghost image frame arrived from the friend.
class _ChatGhostImageReceived extends ChatEvent {
  final OnlineGhostImageFrame frame;
  const _ChatGhostImageReceived(this.frame);
}

/// Internal: burn receipt arrived from the friend (receiver side reports destruction).
class _ChatGhostBurnReceived extends ChatEvent {
  final OnlineGhostBurnFrame frame;
  const _ChatGhostBurnReceived(this.frame);
}

/// Internal: 20-second ghost timer fired — destroy ghost photo bubble.
class _ChatGhostExpired extends ChatEvent {
  final String messageId;
  final bool wasViewed;
  const _ChatGhostExpired(this.messageId, {required this.wasViewed});
}

/// Toggle whether the chat should auto-pick a transport or be locked to radio.
class ChatTransportOverrideChanged extends ChatEvent {
  final TransportOverride newOverride;
  const ChatTransportOverrideChanged(this.newOverride);
  @override
  List<Object?> get props => [newOverride];
}

// ─── Voice events (walkie-talkie PTT) ─────────────────────────────────────────

/// User pressed and is holding the mic button.
class ChatVoicePressDown extends ChatEvent {
  const ChatVoicePressDown();
}

/// User released the mic button.
class ChatVoicePressUp extends ChatEvent {
  const ChatVoicePressUp();
}

/// VoiceService produced a fresh codec-encoded audio frame ready to transmit.
class _ChatLocalFrameCaptured extends ChatEvent {
  final Uint8List encodedAudio;
  const _ChatLocalFrameCaptured(this.encodedAudio);
}

/// A voice envelope arrived from any transport, already decrypted.
class _ChatVoiceFrameReceived extends ChatEvent {
  final VoiceFramePayload payload;
  final String fromId;
  const _ChatVoiceFrameReceived(this.payload, this.fromId);
}

/// No voice frames seen from the remote peer within the idle window.
/// Force-clears the "Friend is talking…" indicator.
class _ChatRemotePttIdleTimeout extends ChatEvent {
  const _ChatRemotePttIdleTimeout();
}

/// Throttled VU level update from the local mic.
class _ChatLocalVuLevelChanged extends ChatEvent {
  final double level;
  const _ChatLocalVuLevelChanged(this.level);
}

/// Permission outcome for the mic, surfaced for the UI to show prompts.
class _ChatMicPermissionResolved extends ChatEvent {
  final bool granted;
  const _ChatMicPermissionResolved(this.granted);
}

/// VoiceBloc state snapshot used to update ChatReady voice UI state.
class _ChatVoiceStateUpdated extends ChatEvent {
  final VoiceState voiceState;
  const _ChatVoiceStateUpdated(this.voiceState);
}

// ─── Expression events ──────────────────────────────────────────────────────

/// User tapped the expression toggle in the chat AppBar.
class ChatExpressionToggleRequested extends ChatEvent {
  const ChatExpressionToggleRequested();
}

/// ExpressionBloc state snapshot used to update ChatReady expression UI state.
class _ChatExpressionStateUpdated extends ChatEvent {
  final ExpressionState expressionState;
  const _ChatExpressionStateUpdated(this.expressionState);
}

/// An encrypted expression frame arrived from the friend via online transport.
class _ChatExpressionRemoteReceived extends ChatEvent {
  final OnlineExpressionFrame frame;
  const _ChatExpressionRemoteReceived(this.frame);
}

// ─── States ────────────────────────────────────────────────────────────────────

abstract class ChatState extends Equatable {
  const ChatState();
  @override
  List<Object?> get props => [];
}

class ChatInitial extends ChatState {
  const ChatInitial();
}

class ChatLoading extends ChatState {
  const ChatLoading();
}

class ChatReady extends ChatState {
  final List<VeilMessage> messages;
  final MessageTransport transport;
  final bool friendOnline;
  final double activeFrequency;
  final double signalStrength;
  final bool isInternetAvailable;
  final String? friendComposingText;
  final TransportOverride transportOverride;

  // ─── Walkie-talkie voice ───────────────────────────────────────────────────
  /// Local PTT button is held down right now.
  final bool isTransmitting;

  /// Friend's PTT button is held down right now.
  final bool remoteTalking;

  /// Voice session id of the active remote PTT, when known.
  final String? remoteSessionId;

  /// Most recent local mic RMS (0..1). Used by the PTT button animation.
  final double localVuLevel;

  /// True once the user has granted RECORD_AUDIO. Null = never asked.
  final bool? micPermissionGranted;

  // ─── Expression monitoring ──────────────────────────────────────────────────
  /// Local camera is active and monitoring expressions.
  final bool isExpressionMonitoring;

  /// Latest detected expression from the local camera.
  final Expression? localExpression;

  /// Expression received from the friend.
  final Expression? friendExpression;

  /// Null = never asked, true = granted, false = denied.
  final bool? cameraPermissionGranted;

  const ChatReady({
    required this.messages,
    required this.transport,
    required this.friendOnline,
    required this.activeFrequency,
    required this.signalStrength,
    required this.isInternetAvailable,
    this.friendComposingText,
    this.transportOverride = TransportOverride.auto,
    this.isTransmitting = false,
    this.remoteTalking = false,
    this.remoteSessionId,
    this.localVuLevel = 0,
    this.micPermissionGranted,
    this.isExpressionMonitoring = false,
    this.localExpression,
    this.friendExpression,
    this.cameraPermissionGranted,
  });

  ChatReady copyWith({
    List<VeilMessage>? messages,
    MessageTransport? transport,
    bool? friendOnline,
    double? activeFrequency,
    double? signalStrength,
    bool? isInternetAvailable,
    String? friendComposingText,
    TransportOverride? transportOverride,
    bool clearFriendComposing = false,
    bool? isTransmitting,
    bool? remoteTalking,
    String? remoteSessionId,
    bool clearRemoteSessionId = false,
    double? localVuLevel,
    bool? micPermissionGranted,
    bool? isExpressionMonitoring,
    Expression? localExpression,
    bool clearLocalExpression = false,
    Expression? friendExpression,
    bool clearFriendExpression = false,
    bool? cameraPermissionGranted,
  }) =>
      ChatReady(
        messages: messages ?? this.messages,
        transport: transport ?? this.transport,
        friendOnline: friendOnline ?? this.friendOnline,
        activeFrequency: activeFrequency ?? this.activeFrequency,
        signalStrength: signalStrength ?? this.signalStrength,
        isInternetAvailable: isInternetAvailable ?? this.isInternetAvailable,
        transportOverride: transportOverride ?? this.transportOverride,
        friendComposingText: clearFriendComposing
            ? null
            : (friendComposingText ?? this.friendComposingText),
        isTransmitting: isTransmitting ?? this.isTransmitting,
        remoteTalking: remoteTalking ?? this.remoteTalking,
        remoteSessionId: clearRemoteSessionId
            ? null
            : (remoteSessionId ?? this.remoteSessionId),
        localVuLevel: localVuLevel ?? this.localVuLevel,
        micPermissionGranted: micPermissionGranted ?? this.micPermissionGranted,
        isExpressionMonitoring: isExpressionMonitoring ?? this.isExpressionMonitoring,
        localExpression: clearLocalExpression
            ? null
            : (localExpression ?? this.localExpression),
        friendExpression: clearFriendExpression
            ? null
            : (friendExpression ?? this.friendExpression),
        cameraPermissionGranted: cameraPermissionGranted ?? this.cameraPermissionGranted,
      );

  @override
  List<Object?> get props => [
        messages,
        transport,
        friendOnline,
        activeFrequency,
        signalStrength,
        isInternetAvailable,
        friendComposingText,
        transportOverride,
        isTransmitting,
        remoteTalking,
        remoteSessionId,
        localVuLevel,
        micPermissionGranted,
        isExpressionMonitoring,
        localExpression,
        friendExpression,
        cameraPermissionGranted,
      ];
}

class ChatError extends ChatState {
  final String message;
  const ChatError(this.message);
  @override
  List<Object?> get props => [message];
}

// ─── BLoC ─────────────────────────────────────────────────────────────────────

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  static const _uuid = Uuid();

  final VeilRadioInterface _radio;
  final BeaconService _beaconService;
  final MeshRouter _meshRouter;
  final ConnectivityService _connectivity;
  final OnlineTransport _onlineTransport;
  final PushService _pushService;
  final KeyManager _keyManager;

  // Cached local keypair for signing outgoing DM packets (same pattern as BeaconService).
  SimpleKeyPair? _cachedKeyPair;

  /// Dedicated BLoC for all walkie-talkie / PTT logic.
  late final VoiceBloc voiceBloc;

  /// Dedicated BLoC for facial expression monitoring.
  late final ExpressionBloc expressionBloc;

  final String _myUserId;
  final String _myUsername;

  FriendConfig? _friend;

  // ── Subscriptions ───────────────────────────────────────────────────────────
  StreamSubscription<RadioPacket>? _radioSub;
  StreamSubscription<String>? _connectedSub;
  StreamSubscription<String>? _disconnectedSub;
  StreamSubscription<bool>? _connectivitySub;
  StreamSubscription<OnlineMessageFrame>? _onlineMsgSub;
  StreamSubscription<OnlineTypingFrame>? _onlineTypingSub;
  StreamSubscription<OnlineAckFrame>? _onlineAckSub;
  StreamSubscription<OnlineVoiceFrame>? _onlineVoiceSub;
  StreamSubscription<bool>? _onlinePresenceSub;
  StreamSubscription<OnlineExpressionFrame>? _onlineExprSub;
  StreamSubscription<OnlineGhostImageFrame>? _onlineGhostImgSub;
  StreamSubscription<OnlineGhostBurnFrame>? _onlineGhostBurnSub;
  StreamSubscription<VoiceState>? _voiceStateSub;
  StreamSubscription<ExpressionState>? _exprStateSub;

  // ── Simulated radio channel (per-pair Supabase Realtime, no DB) ─────────────
  // Backs radio mode when internet is available. Uses a dedicated per-pair
  // channel so packets are never lost in a shared global queue.
  RealtimeChannel? _simRadioChannel;

  // ── In-memory messages (never persisted) ───────────────────────────────────
  final List<VeilMessage> _messages = [];
  final Map<String, Timer> _vanishTimers = {};
  // Ghost photo view state: messageId → whether it was held and seen by receiver
  final Map<String, bool> _ghostViewedMap = {};

  // ── Beacon timeout timer ────────────────────────────────────────────────────
  Timer? _beaconTimeoutTimer;


  String? _composingSessionId;
  int _composingSeq = 0;

  // ── Friend's typing session tracking ───────────────────────────────────────
  String? _friendComposingSessionId;
  int _friendLastSeq = -1;



  ChatBloc({
    required VeilRadioInterface radio,
    required BeaconService beacon,
    required MeshRouter mesh,
    required ConnectivityService connectivity,
    required OnlineTransport onlineTransport,
    required PushService pushService,
    required VoiceService voice,
    required ExpressionService expression,
    required KeyManager keyManager,
    required String myUserId,
    required String myUsername,
  })  : _radio = radio,
        _beaconService = beacon,
        _meshRouter = mesh,
        _connectivity = connectivity,
        _onlineTransport = onlineTransport,
        _pushService = pushService,
        _keyManager = keyManager,
        _myUserId = myUserId,
        _myUsername = myUsername,
        super(const ChatInitial()) {
    // Create the VoiceBloc, owned by ChatBloc.
    voiceBloc = VoiceBloc(voice: voice);
    // Wire broadcast so VoiceBloc can send packets without knowing transports.
    voiceBloc.onBroadcast = _broadcastVoicePayload;
    _voiceStateSub = voiceBloc.stream.listen((voiceState) {
      add(_ChatVoiceStateUpdated(voiceState));
    });

    // Create the ExpressionBloc, owned by ChatBloc.
    expressionBloc = ExpressionBloc(service: expression);
    expressionBloc.onBroadcast = _broadcastExpression;
    expressionBloc.onCleared = _broadcastExpressionCleared;
    _exprStateSub = expressionBloc.stream.listen((exprState) {
      add(_ChatExpressionStateUpdated(exprState));
    });
    on<ChatInitialize>(_onInit);
    on<ChatMessageSendRequested>(_onSend);
    on<ChatComposingChanged>(_onComposingChanged);
    on<_ChatMessageReceived>(_onReceived);
    on<_ChatRadioAckReceived>(_onRadioAckReceived);
    on<_ChatRadioStatusChanged>(_onRadioStatus);
    on<_ChatConnectivityChanged>(_onConnectivityChanged);
    on<_ChatOnlineMessageReceived>(_onOnlineMessageReceived);
    // _ChatOnlineTypingReceived is no longer dispatched — typing frames are
    // decrypted inline in _bindOnlineTransport and dispatched as _ChatTypingDecoded
    // directly. The on<> registration is intentionally removed.
    on<_ChatTypingDecoded>(_onTypingDecoded);
    on<_ChatOnlineAckReceived>(_onOnlineAckReceived);
    on<_ChatMessageExpired>(_onMessageExpired);
    on<_ChatFriendComposingCleared>(_onFriendComposingCleared);
    on<_ChatFriendPresenceChanged>(_onFriendPresenceChanged);
    on<ChatFrequencyHopRequested>(_onFrequencyHop);
    on<ChatTransportOverrideChanged>(_onTransportOverrideChanged);
    on<ChatPingFriendRequested>(_onPingFriendRequested);
    on<ChatMessageRetryRequested>(_onRetry);
    // Voice events delegated to VoiceBloc
    on<ChatVoicePressDown>((_, __) => voiceBloc.add(const VoicePressDown()));
    on<ChatVoicePressUp>((_, __) => voiceBloc.add(const VoicePressUp()));
    on<_ChatLocalFrameCaptured>(
        (e, _) => voiceBloc.add(VoiceLocalFrameCaptured(e.encodedAudio)));
    on<_ChatVoiceFrameReceived>(
        (e, _) => voiceBloc.add(VoiceRemoteFrameReceived(e.payload, e.fromId)));
    on<_ChatRemotePttIdleTimeout>(
        (_, __) => voiceBloc.add(const VoiceRemoteIdleTimeout()));
    on<_ChatLocalVuLevelChanged>(
        (e, _) => voiceBloc.add(VoiceVuLevelChanged(e.level)));
    on<_ChatMicPermissionResolved>(
        // Forward the actual permission result to VoiceBloc so it can update
        // micPermissionGranted state. Previously this sent VoiceVuLevelChanged(0)
        // which discarded the permission outcome entirely.
        (e, _) => voiceBloc.add(VoiceMicPermissionGranted(granted: e.granted)));
    on<_ChatVoiceStateUpdated>(_onVoiceStateUpdated);

    // Expression events
    on<ChatExpressionToggleRequested>(
        (_, __) => expressionBloc.add(const ExpressionToggleRequested()));
    on<_ChatExpressionStateUpdated>(_onExpressionStateUpdated);
    on<_ChatExpressionRemoteReceived>(_onExpressionRemoteReceived);

    // Ghost photo events
    on<ChatGhostPhotoSendRequested>(_onSendGhostPhoto);
    on<_ChatGhostImageReceived>(_onGhostImageReceived);
    on<_ChatGhostBurnReceived>(_onGhostBurnReceived);
    on<_ChatGhostExpired>(_onGhostExpired);
  }

  void _onVoiceStateUpdated(
      _ChatVoiceStateUpdated event, Emitter<ChatState> emit) {
    if (state is! ChatReady) return;
    final s = state as ChatReady;
    emit(s.copyWith(
      isTransmitting: event.voiceState.isTransmitting,
      remoteTalking: event.voiceState.remoteTalking,
      remoteSessionId: event.voiceState.remoteSessionId,
      localVuLevel: event.voiceState.localVuLevel,
      micPermissionGranted: event.voiceState.micPermissionGranted,
    ));
  }

  void _onExpressionStateUpdated(
      _ChatExpressionStateUpdated event, Emitter<ChatState> emit) {
    if (state is! ChatReady) return;
    final s = state as ChatReady;
    emit(s.copyWith(
      isExpressionMonitoring: event.expressionState.isMonitoring,
      localExpression: event.expressionState.localExpression,
      clearLocalExpression: event.expressionState.localExpression == null,
      friendExpression: event.expressionState.friendExpression,
      clearFriendExpression: event.expressionState.friendExpression == null,
      cameraPermissionGranted: event.expressionState.cameraPermissionGranted,
    ));
  }

  Future<void> _onExpressionRemoteReceived(
      _ChatExpressionRemoteReceived event, Emitter<ChatState> emit) async {
    final friend = _friend;
    if (friend == null) return;
    final frame = event.frame;
    if (frame.fromId != friend.friendId) return;
    try {
      final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
      final decrypted = await VeilEncryptor.decrypt(frame.encryptedPayload, keyBytes);
      final payload = jsonDecode(decrypted) as Map<String, dynamic>;
      final exprName = payload['expr'] as String?;
      if (exprName == null) return;
      if (exprName == '__cleared__') {
        expressionBloc.add(const ExpressionRemoteCleared());
      } else {
        final expression = ExpressionSerialization.fromJson(exprName);
        expressionBloc.add(ExpressionRemoteReceived(expression, frame.fromId));
      }
    } catch (e, st) {
      developer.log('Failed to decode expression frame',
          name: 'ChatBloc', error: e, stackTrace: st);
    }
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
      _onlineVoiceSub?.cancel();
      _onlinePresenceSub?.cancel();
      _onlineExprSub?.cancel();
      _onlineGhostImgSub?.cancel();
      _onlineGhostBurnSub?.cancel();
      _onlineMsgSub = null;
      _onlineTypingSub = null;
      _onlineAckSub = null;
      _onlineVoiceSub = null;
      _onlinePresenceSub = null;
      _onlineExprSub = null;
      _onlineGhostImgSub = null;
      _onlineGhostBurnSub = null;
      if (_composingSessionId != null) {
        try {
          await _sendComposingCleared();
        } catch (_) {}
      }
      await _onlineTransport.disconnect();
      _composingSessionId = null;
      _composingSeq = 0;
      // Stop expression monitoring when switching to radio — online-only feature.
      if (expressionBloc.state.isMonitoring) {
        expressionBloc.add(const ExpressionToggleRequested());
      }
      emit(s.copyWith(
        transport: MessageTransport.radio,
        transportOverride: TransportOverride.forceRadio,
        clearFriendComposing: true,
        clearFriendExpression: true,
      ));
    } else {
      // Auto: re-evaluate based on connectivity.
      emit(s.copyWith(transportOverride: TransportOverride.auto));
      if (s.isInternetAvailable) {
        await _bindOnlineTransport();
        if (state is ChatReady) {
          emit((state as ChatReady)
              .copyWith(transport: MessageTransport.online));
        }
      }
    }
  }

  // ─── Ping friend ───────────────────────────────────────────────────────────

  Future<void> _onPingFriendRequested(
    ChatPingFriendRequested event,
    Emitter<ChatState> emit,
  ) async {
    final friend = _friend;
    if (friend == null) return;
    await _pushService.notifyUser(
      toUserId: friend.friendId,
      title: 'Veil — $_myUsername wants to talk 👋',
      body: 'Open the app to reply.',
      friendId: _myUserId,
    );
  }

  // ─── Initialize ────────────────────────────────────────────────────────────

  Future<void> _onInit(ChatInitialize event, Emitter<ChatState> emit) async {
    await _resetForReinitialize();
    emit(const ChatLoading());
    final friend = event.friend;
    _friend = friend;

    // ── Radio subscription: route each packet type correctly ────────────────
    _radioSub = _radio.receivedPackets.listen((packet) async {
      // Skip our own echoed packets
      if (packet.fromId == _myUserId) return;

      if (packet.type == PacketType.relay) {
        final unwrapped = await _meshRouter.processRelayPacket(
          packet: packet,
          knownFriends: [friend],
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
          await _beaconService.processIncomingPacket(packet, [friend]);
        case PacketType.message:
          add(_ChatMessageReceived(packet));
        case PacketType.ack:
          add(_ChatRadioAckReceived(packet));
        case PacketType.voiceStart:
        case PacketType.voiceFrame:
        case PacketType.voiceEnd:
          await _handleIncomingVoiceRadioPacket(packet);
        default:
          break;
      }
    });

    // ── Beacon presence events ───────────────────────────────────────────────
    _connectedSub = _beaconService.onFriendConnected.listen((connectedId) {
      add(const _ChatRadioStatusChanged(true));
      // Store-and-forward: drain any queued outbox packets for this relay.
      _meshRouter.onRelayBeaconReceived(friend);
    });
    _disconnectedSub = _beaconService.onFriendDisconnected.listen((_) {
      add(const _ChatRadioStatusChanged(false));
    });

    // Start sending beacons so the friend knows we're here
    _beaconService.startBeaconing([friend]);

    // Periodic timeout check (3× beacon interval = 90 s before "gone")
    _beaconTimeoutTimer = Timer.periodic(_kBeaconInterval, (_) {
      _beaconService.checkTimeouts([friend]);
    });


    // ── Voice (walkie-talkie) — delegated to VoiceBloc ───────────────────────
    final isOnline = _connectivity.isOnline;
    voiceBloc.configure(
      friend: friend,
      isOnline: isOnline,
      hasLoraBacking: _radio.hasLoraBacking,
    );
    voiceBloc.bindVoiceStreams();

    // ── Expression monitoring — configure for this friend ────────────────────
    expressionBloc.configure(friend: friend, isOnline: isOnline);

    // ── Simulated radio: per-pair channel (reliable even on partial internet) ──
    await _bindSimRadio();

    // ── Connectivity → transport selection ──────────────────────────────────
    _connectivitySub = _connectivity.isOnlineStream.listen((isOnline) {
      add(_ChatConnectivityChanged(isOnline));
    });

    final initiallyOnline = _connectivity.isOnline;
    if (initiallyOnline) await _bindOnlineTransport();

    // When offline with no LoRa backing, keep transport as `online` so the
    // no-fallback warning banner is visible. Switching to `radio` without
    // hardware just silently fails — users must know they have no transport.
    final initialTransport = (!initiallyOnline && !_radio.hasLoraBacking)
        ? MessageTransport.online
        : (initiallyOnline ? MessageTransport.online : MessageTransport.radio);

    emit(ChatReady(
      messages: const [],
      transport: initialTransport,
      friendOnline: false,
      activeFrequency: friend.primaryFrequency,
      signalStrength: _radio.signalStrengthDbm,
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
    final friend = _friend;
    if (friend == null) return;
    final pair = [_myUserId, friend.friendId]..sort();
    final channelName = 'veil:sim_radio:${pair[0]}:${pair[1]}';

    _simRadioChannel = Supabase.instance.client.channel(channelName);
    final ready = Completer<void>();

    _simRadioChannel!
        .onBroadcast(
      event: 'radio_packet',
      callback: (payload) {
        try {
          // supabase_flutter v2 wraps broadcast payloads as
          // {event, payload: {packet: ...}, type} in some builds.
          final inner = payload['payload'] is Map<String, dynamic>
              ? payload['payload'] as Map<String, dynamic>
              : payload;
          final packetMap = inner['packet'] as Map<String, dynamic>?;
          if (packetMap == null) return;
          final packet = RadioPacket.fromJson(packetMap);
          if (packet.fromId == _myUserId) return; // skip own echo
          if (packet.fromId != friend.friendId) return;
          switch (packet.type) {
            case PacketType.message:
              add(_ChatMessageReceived(packet));
            case PacketType.ack:
              add(_ChatRadioAckReceived(packet));
            case PacketType.voiceStart:
            case PacketType.voiceFrame:
            case PacketType.voiceEnd:
              unawaited(_handleIncomingVoiceRadioPacket(packet));
            default:
              break;
          }
        } catch (e, st) {
          developer.log(
            'Failed to decode simulated radio packet',
            name: 'ChatBloc',
            error: e,
            stackTrace: st,
          );
        }
      },
    )
        .subscribe((status, _) {
      if (!ready.isCompleted && status == RealtimeSubscribeStatus.subscribed) {
        ready.complete();
      }
    });

    // Wait for the channel to be ready, but don't block forever if Supabase
    // is unreachable (e.g. truly offline — UDP is the fallback in that case).
    try {
      await ready.future.timeout(const Duration(seconds: 5));
    } on TimeoutException catch (e, st) {
      developer.log(
        'Simulated radio subscribe timed out',
        name: 'ChatBloc',
        error: e,
        stackTrace: st,
      );
    }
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
    final friend = _friend;
    if (friend == null) return;
    await _onlineTransport.connect(myId: _myUserId, friendId: friend.friendId);

    _onlineMsgSub?.cancel();
    _onlineTypingSub?.cancel();
    _onlineAckSub?.cancel();
    _onlineVoiceSub?.cancel();
    _onlinePresenceSub?.cancel();
    _onlineExprSub?.cancel();
    _onlineGhostImgSub?.cancel();
    _onlineGhostBurnSub?.cancel();

    _onlineMsgSub = _onlineTransport.incomingMessages.listen((f) {
      if (f.toId == _myUserId && f.fromId == friend.friendId) {
        add(_ChatOnlineMessageReceived(f));
      }
    });
    _onlineTypingSub = _onlineTransport.incomingTyping.listen((f) async {
      if (f.toId != _myUserId || f.fromId != friend.friendId) return;
      if (f.cleared) {
        _friendComposingSessionId = null;
        _friendLastSeq = -1;
        add(const _ChatTypingDecoded(null));
        return;
      }
      // Drop out-of-order frames (same session, older seq)
      if (f.sessionId == _friendComposingSessionId && f.seq <= _friendLastSeq) {
        return;
      }
      _friendComposingSessionId = f.sessionId;
      _friendLastSeq = f.seq;
      // Decrypt here, outside the BLoC event queue, so the handler is instant.
      try {
        final keyBytes =
            VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
        final decrypted =
            await VeilEncryptor.decrypt(f.encryptedPayload, keyBytes);
        final payload = jsonDecode(decrypted) as Map<String, dynamic>;
        add(_ChatTypingDecoded(payload['text'] as String? ?? ''));
      } catch (e, st) {
        developer.log(
          'Failed to decode typing frame',
          name: 'ChatBloc',
          error: e,
          stackTrace: st,
        );
      }
    });
    _onlineAckSub = _onlineTransport.incomingAcks.listen((ack) {
      if (ack.toId == _myUserId && ack.fromId == friend.friendId) {
        add(_ChatOnlineAckReceived(ack));
      }
    });
    _onlinePresenceSub = _onlineTransport.friendPresence.listen((isPresent) {
      add(_ChatFriendPresenceChanged(isPresent));
    });
    _onlineVoiceSub = _onlineTransport.incomingVoice.listen((frame) async {
      if (frame.toId != _myUserId || frame.fromId != friend.friendId) return;
      try {
        final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
        final decrypted =
            await VeilEncryptor.decryptBytes(frame.encryptedPayload, keyBytes);
        final payload = VoiceFramePayload.fromJsonBytes(decrypted);
        add(_ChatVoiceFrameReceived(payload, frame.fromId));
      } catch (e, st) {
        developer.log(
          'Failed to decode online voice frame',
          name: 'ChatBloc',
          error: e,
          stackTrace: st,
        );
      }
    });

    // Expression frames — decryption delegated to _onExpressionRemoteReceived
    _onlineExprSub = _onlineTransport.incomingExpressions.listen((frame) {
      if (frame.fromId != friend.friendId) return;
      add(_ChatExpressionRemoteReceived(frame));
    });

    // Ghost image and burn frames
    _onlineGhostImgSub = _onlineTransport.incomingGhostImages.listen((frame) {
      if (frame.toId == _myUserId && frame.fromId == friend.friendId) {
        add(_ChatGhostImageReceived(frame));
      }
    });
    _onlineGhostBurnSub = _onlineTransport.incomingGhostBurns.listen((frame) {
      if (frame.toId == _myUserId && frame.fromId == friend.friendId) {
        add(_ChatGhostBurnReceived(frame));
      }
    });
  }

  // ─── Send ──────────────────────────────────────────────────────────────────

  Future<void> _onSend(
      ChatMessageSendRequested event, Emitter<ChatState> emit) async {
    if (_friend == null || event.text.trim().isEmpty) return;
    if (state is! ChatReady) return;

    final transport = (state as ChatReady).transport;
    if (transport == MessageTransport.online) {
      await _sendOnline(event.text, emit);
    } else {
      await _sendRadio(event.text, emit);
    }
  }

  Future<void> _onRetry(
      ChatMessageRetryRequested event, Emitter<ChatState> emit) async {
    final idx = _messages.indexWhere(
        (m) => m.id == event.messageId && m.status == MessageStatus.failed);
    if (idx == -1) return;
    final failed = _messages[idx];
    _messages.removeAt(idx);
    _emitReady(emit);
    if (failed.transport == MessageTransport.online) {
      await _sendOnline(failed.plaintext, emit);
    } else {
      await _sendRadio(failed.plaintext, emit);
    }
  }

  Future<void> _sendRadio(String text, Emitter<ChatState> emit) async {
    final id = _uuid.v4();
    final msg = VeilMessage(
      id: id,
      conversationId: _friend!.id,
      fromId: _myUserId,
      toId: _friend!.friendId,
      plaintext: text,
      status: MessageStatus.sending,
      transport: MessageTransport.radio,
      timestamp: DateTime.now(),
      isMe: true,
    );
    _messages.add(msg);
    _emitReady(emit);

    try {
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({'text': text, 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);

      // Sign the packet with our Ed25519 identity key.
      _cachedKeyPair ??= await _keyManager.loadKeyPair();
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: id,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, _cachedKeyPair!);

      final packet = RadioPacket(
        packetId: id,
        fromId: _myUserId,
        toId: _friend!.friendId,
        encryptedPayload: encrypted,
        signature: sig,
        timestamp: now,
        type: PacketType.message,
      );
      await _radio.transmit(packet);
      await _transmitSimRadio(
          packet); // per-pair channel for reliable simulation

      _updateStatus(id, MessageStatus.sent);
    } catch (_) {
      _updateStatus(id, MessageStatus.failed);
    }
    _emitReady(emit);
  }

  Future<void> _sendOnline(String text, Emitter<ChatState> emit) async {
    final id = _uuid.v4();
    final expires = DateTime.now().add(_kVanishAfter);
    final msg = VeilMessage(
      id: id,
      conversationId: _friend!.id,
      fromId: _myUserId,
      toId: _friend!.friendId,
      plaintext: text,
      status: MessageStatus.sending,
      transport: MessageTransport.online,
      timestamp: DateTime.now(),
      isMe: true,
      expiresAt: expires,
    );
    _messages.add(msg);
    _emitReady(emit);

    try {
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({'text': text, 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);

      // Sign the packet with our Ed25519 identity key.
      _cachedKeyPair ??= await _keyManager.loadKeyPair();
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: id,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, _cachedKeyPair!);

      await _onlineTransport.sendMessage(OnlineMessageFrame(
        packetId: id,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
        signature: sig,
      ));

      // Tell the friend our composing session is done so their preview vanishes
      await _sendComposingCleared();

      // Fire-and-forget: push notification for when the recipient's app is killed.
      // The body is intentionally generic — no plaintext ever leaves the device.
      unawaited(_pushService.notifyUser(
        toUserId: _friend!.friendId,
        title: _friend!.friendUsername,
        body: '🔒 New encrypted message',
        friendId: _myUserId,
      ));

      _updateStatus(id, MessageStatus.sent);
    } catch (_) {
      _updateStatus(id, MessageStatus.failed);
    }

    _scheduleVanish(id, expires);
    _emitReady(emit);
  }

  // ─── Radio receive ─────────────────────────────────────────────────────────

  Future<void> _onReceived(
      _ChatMessageReceived event, Emitter<ChatState> emit) async {
    if (_friend == null || event.packet.type != PacketType.message) return;
    if (event.packet.isExpired) return;
    if (_messages.any((m) => m.id == event.packet.packetId)) return;

    try {
      // Decryption is the hard authentication gate — only someone with the
      // shared key (derived from the pairing) can produce valid ciphertext.
      // Signature verification is best-effort: the DB key may be stale until
      // the friend re-logs in to sync it; we don't want that to break chat.
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted =
          await VeilEncryptor.decrypt(event.packet.encryptedPayload, keyBytes);
      final payloadJson = jsonDecode(decrypted) as Map<String, dynamic>;
      final text = payloadJson['text'] as String? ?? '';

      _messages.add(VeilMessage(
        id: event.packet.packetId,
        conversationId: _friend!.id,
        fromId: event.packet.fromId,
        toId: _myUserId,
        plaintext: text,
        status: MessageStatus.delivered,
        transport: MessageTransport.radio,
        timestamp: DateTime.fromMillisecondsSinceEpoch(event.packet.timestamp),
        isMe: false,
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
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({'msgAck': original.packetId, 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);

      // Sign the ACK so the receiver can verify it came from us.
      _cachedKeyPair ??= await _keyManager.loadKeyPair();
      final ackId = _uuid.v4();
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: ackId,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, _cachedKeyPair!);

      final ackPacket = RadioPacket(
        packetId: ackId,
        fromId: _myUserId,
        toId: _friend!.friendId,
        encryptedPayload: encrypted,
        signature: sig,
        timestamp: now,
        type: PacketType.ack,
      );
      await _radio.transmit(ackPacket);
      await _transmitSimRadio(ackPacket);
    } catch (_) {/* best-effort */}
  }

  Future<void> _onRadioAckReceived(
      _ChatRadioAckReceived event, Emitter<ChatState> emit) async {
    if (_friend == null) return;
    if (event.packet.fromId != _friend!.friendId) return;
    if (event.packet.isExpired) return;

    try {
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted =
          await VeilEncryptor.decrypt(event.packet.encryptedPayload, keyBytes);
      final payload = jsonDecode(decrypted) as Map<String, dynamic>;
      final msgAckId = payload['msgAck'] as String?;
      if (msgAckId == null) return; // beacon ACK or unrelated — ignore

      final idx = _messages.indexWhere((m) => m.id == msgAckId && m.isMe);
      if (idx != -1 && _messages[idx].status == MessageStatus.sent) {
        _messages[idx] =
            _messages[idx].copyWith(status: MessageStatus.delivered);
        _emitReady(emit);
      }
    } catch (e, st) {
      developer.log(
        'Failed to process radio ack',
        name: 'ChatBloc',
        error: e,
        stackTrace: st,
      );
    }
  }

  // ─── Online receive ────────────────────────────────────────────────────────

  Future<void> _onOnlineMessageReceived(
      _ChatOnlineMessageReceived event, Emitter<ChatState> emit) async {
    if (_friend == null) return;
    final f = event.frame;

    if (_messages.any((m) => m.id == f.packetId)) return;

    try {
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted =
          await VeilEncryptor.decrypt(f.encryptedPayload, keyBytes);
      final payloadJson = jsonDecode(decrypted) as Map<String, dynamic>;
      final text = payloadJson['text'] as String? ?? '';

      final expires = DateTime.now().add(_kVanishAfter);
      _messages.add(VeilMessage(
        id: f.packetId,
        conversationId: _friend!.id,
        fromId: f.fromId,
        toId: _myUserId,
        plaintext: text,
        status: MessageStatus.delivered,
        transport: MessageTransport.online,
        timestamp: DateTime.fromMillisecondsSinceEpoch(f.timestamp),
        isMe: false,
        expiresAt: expires,
      ));
      _scheduleVanish(f.packetId, expires);

      // Friend's preview bubble is no longer needed
      _friendComposingSessionId = null;
      _friendLastSeq = -1;

      if (state is ChatReady) {
        emit((state as ChatReady).copyWith(
          messages: List.from(_messages),
          clearFriendComposing: true,
        ));
      }

      // Acknowledge receipt so sender's message shows double-checkmark
      await _sendOnlineAck(f.packetId, f.fromId);
    } catch (e) {
      developer.log('Failed to process online message',
          name: 'ChatBloc', error: e);
    }
  }

  Future<void> _sendOnlineAck(String originalId, String toId) async {
    if (_friend == null) return;
    try {
      const sig = ''; // AES-GCM authenticated — Ed25519 signing bypassed for ACKs
      final now = DateTime.now().millisecondsSinceEpoch;
      await _onlineTransport.sendAck(OnlineAckFrame(
        originalId: originalId,
        fromId: _myUserId,
        toId: toId,
        timestamp: now,
        signature: sig,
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
      final keyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final encrypted = await VeilEncryptor.encrypt(
          jsonEncode({'text': text, 'ts': now}), keyBytes);

      // Typing frames are authenticated by AES-256-GCM (only the keyholder can
      // encrypt), so we skip Ed25519 signing here — saves ~15-30 ms per keystroke
      // on both sender and receiver.
      await _onlineTransport.sendTyping(OnlineTypingFrame(
        sessionId: _composingSessionId!,
        seq: ++_composingSeq,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
        signature: '',
        cleared: false,
      ));
    } catch (e, st) {
      developer.log(
        'Failed to send composing frame',
        name: 'ChatBloc',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<void> _sendComposingCleared() async {
    final session = _composingSessionId;
    _composingSessionId = null;
    _composingSeq = 0;
    if (session == null || _friend == null) return;

    try {
      await _onlineTransport.sendTyping(OnlineTypingFrame(
        sessionId: session,
        seq: 1 << 30,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        encryptedPayload: '',
        signature: '',
        cleared: true,
      ));
    } catch (e, st) {
      developer.log(
        'Failed to send composing cleared frame',
        name: 'ChatBloc',
        error: e,
        stackTrace: st,
      );
    }
  }

  // ─── Online typing received ────────────────────────────────────────────────

  // _onOnlineTypingReceived intentionally removed — this event is never dispatched.
  // Typing frames are decrypted inline in _bindOnlineTransport and dispatched as
  // _ChatTypingDecoded directly, bypassing the BLoC event queue for lower latency.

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
    _friendLastSeq = -1;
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

  // ─── Ghost Photo ───────────────────────────────────────────────────────────

  static const _kGhostBucket = 'ghost-photos';
  static const _kGhostExpireSec = 20;
  static const _kSignedUrlExpirySec = 300; // 5 minutes for download window

  Future<void> _onSendGhostPhoto(
    ChatGhostPhotoSendRequested event,
    Emitter<ChatState> emit,
  ) async {
    if (_friend == null || state is! ChatReady) return;
    if ((state as ChatReady).transport != MessageTransport.online) {
      // Ghost photos require an internet connection — tell the user
      globalScaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Row(children: [
            Icon(Icons.wifi_off_rounded, color: Colors.white, size: 16),
            SizedBox(width: 10),
            Expanded(child: Text('Ghost Photos require an internet connection')),
          ]),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final id = _uuid.v4();

    // Optimistic sender bubble (pending burn status)
    final senderMsg = VeilMessage(
      id:             id,
      conversationId: _friend!.id,
      fromId:         _myUserId,
      toId:           _friend!.friendId,
      plaintext:      '',
      status:         MessageStatus.sending,
      transport:      MessageTransport.online,
      timestamp:      DateTime.now(),
      isMe:           true,
      messageType:    MessageType.ghostPhoto,
      ghostBurnStatus: GhostBurnStatus.pending,
    );
    _messages.add(senderMsg);
    _emitReady(emit);

    try {
      // 1. Generate a fresh ephemeral AES-256 key for this single photo
      final ghostKeyBytes = VeilEncryptor.generateKey();

      // 2. Encrypt the image bytes with the ephemeral key
      final encryptedBlobB64 =
          await VeilEncryptor.encryptBytes(event.photoBytes, ghostKeyBytes);
      // The encryptedBlobB64 is already base64 — upload the base64 string as bytes
      final encryptedBlob = Uint8List.fromList(utf8.encode(encryptedBlobB64));

      // 3. Upload the encrypted blob to ghost-photos bucket
      final storagePath = '$_myUserId/$id.bin';
      final supabase = Supabase.instance.client;
      await supabase.storage.from(_kGhostBucket).uploadBinary(
            storagePath,
            encryptedBlob,
            fileOptions: const FileOptions(contentType: 'application/octet-stream'),
          );

      // 4. Get a short-lived signed URL (5 minute window)
      final signedUrl = await supabase.storage
          .from(_kGhostBucket)
          .createSignedUrl(storagePath, _kSignedUrlExpirySec);

      // 5. Pack inner payload: URL + ephemeral key (base64) + expiry
      final innerPayload = jsonEncode({
        'ghost': true,
        'url':   signedUrl,
        'key':   VeilEncryptor.keyToBase64(ghostKeyBytes),
        'exp':   _kGhostExpireSec,
      });

      // 6. Encrypt inner payload with shared friend key (outer X25519-derived AES envelope)
      final outerKeyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final encrypted = await VeilEncryptor.encrypt(innerPayload, outerKeyBytes);

      // 7. Sign
      _cachedKeyPair ??= await _keyManager.loadKeyPair();
      final now = DateTime.now().millisecondsSinceEpoch;
      final signBytes = VeilSigner.packetSigningBytes(
        packetId: id,
        fromId: _myUserId,
        toId: _friend!.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
      );
      final sig = await VeilSigner.sign(signBytes, _cachedKeyPair!);

      // 8. Send ghost_img frame
      await _onlineTransport.sendGhostImage(OnlineGhostImageFrame(
        packetId:         id,
        fromId:           _myUserId,
        toId:             _friend!.friendId,
        timestamp:        now,
        encryptedPayload: encrypted,
        signature:        sig,
      ));

      _updateStatus(id, MessageStatus.sent);
    } catch (e, st) {
      developer.log('Failed to send ghost photo',
          name: 'ChatBloc', error: e, stackTrace: st);
      _updateStatus(id, MessageStatus.failed);
    }

    _emitReady(emit);
  }

  Future<void> _onGhostImageReceived(
    _ChatGhostImageReceived event,
    Emitter<ChatState> emit,
  ) async {
    if (_friend == null) return;
    final f = event.frame;

    if (_messages.any((m) => m.id == f.packetId)) return;

    try {
      // Decrypt outer envelope to get inner ghost payload
      final outerKeyBytes =
          VeilEncryptor.keyFromBase64(_friend!.sharedEncryptionKey);
      final decrypted = await VeilEncryptor.decrypt(f.encryptedPayload, outerKeyBytes);
      final inner = jsonDecode(decrypted) as Map<String, dynamic>;

      if (inner['ghost'] != true) return; // not a ghost frame

      final signedUrl = inner['url'] as String;
      final keyB64    = inner['key'] as String;
      final ghostKey  = VeilEncryptor.keyFromBase64(keyB64);

      final deliveredAt = DateTime.now();

      _ghostViewedMap[f.packetId] = false;

      _messages.add(VeilMessage(
        id:               f.packetId,
        conversationId:   _friend!.id,
        fromId:           f.fromId,
        toId:             _myUserId,
        plaintext:        '',
        status:           MessageStatus.delivered,
        transport:        MessageTransport.online,
        timestamp:        DateTime.fromMillisecondsSinceEpoch(f.timestamp),
        isMe:             false,
        messageType:      MessageType.ghostPhoto,
        ghostKey:         ghostKey,
        ghostSignedUrl:   signedUrl,
        ghostDeliveredAt: deliveredAt,
      ));

      _emitReady(emit);

      // Alert user about the ghost photo ticking (only when chat is open but
      // not actively looking at it — e.g. another conversation is visible).
      if (NotificationService.currentlyViewingFriendId != f.fromId) {
        globalScaffoldMessengerKey.currentState?.showSnackBar(
          SnackBar(
            content: Row(children: [
              const Text('🔥', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                '${_friend!.friendUsername} sent a Ghost Photo — ${_kGhostExpireSec}s to view!',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ]),
            backgroundColor: const Color(0xFF7C3AED),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
      }

      // Start 20-second ghost countdown

      _vanishTimers[f.packetId]?.cancel();
      _vanishTimers[f.packetId] = Timer(
        const Duration(seconds: _kGhostExpireSec),
        () => add(_ChatGhostExpired(
          f.packetId,
          wasViewed: _ghostViewedMap[f.packetId] ?? false,
        )),
      );

      // Send delivery ack to sender
      await _sendOnlineAck(f.packetId, f.fromId);
    } catch (e, st) {
      developer.log('Failed to process ghost image',
          name: 'ChatBloc', error: e, stackTrace: st);
    }
  }

  /// Called by the UI when the receiver holds their finger to view the ghost photo.
  void markGhostViewed(String messageId) {
    _ghostViewedMap[messageId] = true;
    final idx = _messages.indexWhere((m) => m.id == messageId);
    if (idx != -1) {
      _messages[idx] = _messages[idx].copyWith(ghostViewed: true);
    }
  }

  Future<void> _onGhostExpired(
    _ChatGhostExpired event,
    Emitter<ChatState> emit,
  ) async {
    _vanishTimers.remove(event.messageId);
    _ghostViewedMap.remove(event.messageId);

    // Use an index-based lookup so that if the message was already removed
    // (e.g. duplicate event) we exit cleanly without touching the wrong message
    // or crashing on _messages.first when the list is empty.
    final expiredIdx = _messages.indexWhere((m) => m.id == event.messageId);
    if (expiredIdx == -1) return; // Already removed, nothing to do.
    final expiredMsg = _messages[expiredIdx];

    final hasUrl = expiredMsg.ghostSignedUrl != null;

    // Remove message from list
    _messages.removeAt(expiredIdx);
    _emitReady(emit);

    // Clean up the encrypted blob from Supabase storage (receiver side only —
    // sender never downloads, so only receiver needs to delete).
    if (hasUrl && !expiredMsg.isMe && _friend != null) {
      unawaited(_deleteGhostBlob(event.messageId, expiredMsg.ghostSignedUrl!));
    }

    // Send burn receipt to the sender
    if (_friend != null) {
      unawaited(_onlineTransport.sendGhostBurn(OnlineGhostBurnFrame(
        originalId: event.messageId,
        fromId:     _myUserId,
        toId:       _friend!.friendId,
        viewed:     event.wasViewed,
        timestamp:  DateTime.now().millisecondsSinceEpoch,
      )));
    }
  }

  /// Delete the ghost blob from Supabase after the 20s timer expires.
  Future<void> _deleteGhostBlob(String messageId, String signedUrl) async {
    try {
      // Derive the storage path from the signed URL
      // URL format: .../ghost-photos/userId/uuid.bin?token=...
      final uri   = Uri.parse(signedUrl);
      final parts = uri.pathSegments;
      final bucketIdx = parts.indexOf(_kGhostBucket);
      if (bucketIdx < 0 || bucketIdx >= parts.length - 1) return;
      final storagePath = parts.sublist(bucketIdx + 1).join('/');

      await Supabase.instance.client.storage
          .from(_kGhostBucket)
          .remove([storagePath]);
    } catch (e) {
      developer.log('Ghost blob cleanup failed',
          name: 'ChatBloc', error: e);
    }
  }



  void _onGhostBurnReceived(
    _ChatGhostBurnReceived event,
    Emitter<ChatState> emit,
  ) {
    final burn = event.frame;
    final idx = _messages.indexWhere((m) => m.id == burn.originalId && m.isMe);
    if (idx == -1) return;

    _messages[idx] = _messages[idx].copyWith(
      ghostBurnStatus:
          burn.viewed ? GhostBurnStatus.seen : GhostBurnStatus.expiredUnseen,
    );
    _emitReady(emit);
  }


  // ─── Connectivity ──────────────────────────────────────────────────────────


  Future<void> _onConnectivityChanged(
      _ChatConnectivityChanged event, Emitter<ChatState> emit) async {
    if (state is! ChatReady) return;
    final s = state as ChatReady;

    // If user has forced radio mode, never auto-switch to online.
    final canGoOnline = s.transportOverride != TransportOverride.forceRadio;

    if (event.isOnline &&
        canGoOnline &&
        (s.transport != MessageTransport.online ||
            !_onlineTransport.isConnected)) {
      await _bindOnlineTransport();
      emit(s.copyWith(
        transport: MessageTransport.online,
        isInternetAvailable: true,
        clearFriendComposing: true,
      ));
    } else if (!event.isOnline &&
        s.transport != MessageTransport.radio &&
        _radio.hasLoraBacking) {
      // Only auto-switch to radio if a real LoRa device is connected.
      // Without hardware, stay put — the simulated radio is not a useful fallback.
      _onlineMsgSub?.cancel();
      _onlineTypingSub?.cancel();
      _onlineAckSub?.cancel();
      _onlineVoiceSub?.cancel();
      _onlinePresenceSub?.cancel();
      _onlineExprSub?.cancel();
      _onlineMsgSub = null;
      _onlineTypingSub = null;
      _onlineAckSub = null;
      _onlineVoiceSub = null;
      _onlinePresenceSub = null;
      _onlineExprSub = null;
      if (_composingSessionId != null) {
        try {
          await _sendComposingCleared();
        } catch (_) {}
      }
      await expressionBloc.shutdown();
      await _onlineTransport.disconnect();
      _composingSessionId = null;
      _composingSeq = 0;
      emit(s.copyWith(
        transport: MessageTransport.radio,
        isInternetAvailable: false,
        clearFriendComposing: true,
        clearFriendExpression: true,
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
    // Cycle through primary + all backups so we never get stuck on the first
    // backup when the current frequency is primary (indexOf would return -1).
    final all = [_friend!.primaryFrequency, ..._friend!.backupFrequencies];
    if (all.length <= 1) return;

    final current =
        (state as ChatReady?)?.activeFrequency ?? _friend!.primaryFrequency;
    final nextIdx = (all.indexOf(current) + 1) % all.length;
    final nextFreq = all[nextIdx];
    await _radio.switchFrequency(nextFreq);

    if (state is ChatReady) {
      emit((state as ChatReady).copyWith(activeFrequency: nextFreq));
    }
  }

  // ─── Voice (walkie-talkie PTT) ─────────────────────────────────────────────

  /// Decrypt a voice RadioPacket and dispatch as a BLoC event.
  /// Radio voice envelopes use the compact binary form (LoRa-friendly).
  Future<void> _handleIncomingVoiceRadioPacket(RadioPacket packet) async {
    final friend = _friend;
    if (friend == null) return;
    try {
      final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
      final plain =
          await VeilEncryptor.decryptBytes(packet.encryptedPayload, keyBytes);
      final payload = VoiceFramePayload.fromBinary(plain);
      add(_ChatVoiceFrameReceived(payload, packet.fromId));
    } catch (e, st) {
      // Bad MAC = wrong key = not from our friend. Drop silently.
      developer.log('Failed to decode radio voice packet',
          name: 'ChatBloc', error: e, stackTrace: st);
    }
  }

  /// Fan-out a voice envelope on every transport currently bound:
  ///   - radio + sim radio: always (binary envelope inside RadioPacket)
  ///   - online: when we're in MessageTransport.online (JSON envelope)
  /// Frames are AES-GCM authenticated; only start/end are Ed25519-signed.
  Future<void> _broadcastVoicePayload(
      VoiceFramePayload payload, bool isOnline) async {
    final packetType = payload.kind == VoiceKind.start
        ? PacketType.voiceStart
        : (payload.kind == VoiceKind.frame
            ? PacketType.voiceFrame
            : PacketType.voiceEnd);

    final friend = _friend;
    if (friend == null) return;

    final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
    final now = payload.timestamp;
    final pid = _uuid.v4();
    final isFrame = payload.kind == VoiceKind.frame;

    // Radio path: binary envelope, smaller on the wire.
    try {
      final radioPlain = payload.toBinary();
      final radioEncrypted =
          await VeilEncryptor.encryptBytes(radioPlain, keyBytes);

      String sig = '';
      if (!isFrame) {
        // Sign voice start/end frames with our Ed25519 identity key.
        _cachedKeyPair ??= await _keyManager.loadKeyPair();
        final signBytes = VeilSigner.packetSigningBytes(
          packetId: pid,
          fromId: _myUserId,
          toId: friend.friendId,
          timestamp: now,
          encryptedPayload: radioEncrypted,
        );
        sig = await VeilSigner.sign(signBytes, _cachedKeyPair!);
      }

      final packet = RadioPacket(
        packetId: pid,
        fromId: _myUserId,
        toId: friend.friendId,
        encryptedPayload: radioEncrypted,
        signature: sig,
        timestamp: now,
        type: packetType,
      );
      // Fire on all radio backings (UDP / LoRa / sim_radio Supabase channel).
      await _radio.transmit(packet);
      await _transmitSimRadio(packet);
    } catch (e, st) {
      developer.log('voice radio transmit failed',
          name: 'ChatBloc', error: e, stackTrace: st);
    }

    // Online path: JSON envelope, easier to debug, no signature per frame.
    final inOnline = state is ChatReady &&
        (state as ChatReady).transport == MessageTransport.online;
    if (inOnline) {
      try {
        final jsonPlain = payload.toJsonBytes();
        final encrypted = await VeilEncryptor.encryptBytes(jsonPlain, keyBytes);
        await _onlineTransport.sendVoice(OnlineVoiceFrame(
          fromId: _myUserId,
          toId: friend.friendId,
          timestamp: now,
          encryptedPayload: encrypted,
        ));
      } catch (e, st) {
        developer.log('voice online send failed',
            name: 'ChatBloc', error: e, stackTrace: st);
      }
    }
  }

  // ─── Expression broadcast (encrypted label via online transport) ───────────

  /// Encrypt and broadcast a local expression label to the friend.
  Future<void> _broadcastExpression(Expression expression) async {
    final friend = _friend;
    if (friend == null) return;
    final inOnline = state is ChatReady &&
        (state as ChatReady).transport == MessageTransport.online;
    if (!inOnline) return;

    try {
      final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({'expr': expression.toJson(), 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);
      await _onlineTransport.sendExpression(OnlineExpressionFrame(
        fromId: _myUserId,
        toId: friend.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
      ));
    } catch (e, st) {
      developer.log('expression broadcast failed',
          name: 'ChatBloc', error: e, stackTrace: st);
    }
  }

  /// Notify the friend that we stopped expression monitoring.
  Future<void> _broadcastExpressionCleared() async {
    final friend = _friend;
    if (friend == null) return;
    final inOnline = state is ChatReady &&
        (state as ChatReady).transport == MessageTransport.online;
    if (!inOnline) return;

    try {
      final keyBytes = VeilEncryptor.keyFromBase64(friend.sharedEncryptionKey);
      final now = DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({'expr': '__cleared__', 'ts': now});
      final encrypted = await VeilEncryptor.encrypt(payload, keyBytes);
      await _onlineTransport.sendExpression(OnlineExpressionFrame(
        fromId: _myUserId,
        toId: friend.friendId,
        timestamp: now,
        encryptedPayload: encrypted,
      ));
    } catch (e, st) {
      developer.log('expression cleared broadcast failed',
          name: 'ChatBloc', error: e, stackTrace: st);
    }
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  Future<void> _resetForReinitialize() async {
    await _radioSub?.cancel();
    _radioSub = null;
    await _connectedSub?.cancel();
    _connectedSub = null;
    await _disconnectedSub?.cancel();
    _disconnectedSub = null;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    await _onlineMsgSub?.cancel();
    _onlineMsgSub = null;
    await _onlineTypingSub?.cancel();
    _onlineTypingSub = null;
    await _onlineAckSub?.cancel();
    _onlineAckSub = null;
    await _onlineVoiceSub?.cancel();
    _onlineVoiceSub = null;
    await _onlinePresenceSub?.cancel();
    _onlinePresenceSub = null;
    await _onlineExprSub?.cancel();
    _onlineExprSub = null;
    // Cancel ghost image/burn subscriptions (previously missing, caused leaks).
    await _onlineGhostImgSub?.cancel();
    _onlineGhostImgSub = null;
    await _onlineGhostBurnSub?.cancel();
    _onlineGhostBurnSub = null;

    _beaconTimeoutTimer?.cancel();
    _beaconTimeoutTimer = null;
    _beaconService.stopBeaconing();

    for (final t in _vanishTimers.values) {
      t.cancel();
    }
    _vanishTimers.clear();
    _messages.clear();
    _composingSessionId = null;
    _composingSeq = 0;
    _friendComposingSessionId = null;
    _friendLastSeq = -1;

    if (_simRadioChannel != null) {
      await Supabase.instance.client.removeChannel(_simRadioChannel!);
      _simRadioChannel = null;
    }

    await _onlineTransport.disconnect();

    // Voice cleanup — delegated to VoiceBloc
    await voiceBloc.unbindVoiceStreams();

    // Expression cleanup — stop camera if monitoring
    await expressionBloc.shutdown();
  }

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
    await _voiceStateSub?.cancel();
    _voiceStateSub = null;
    await _radioSub?.cancel();
    _radioSub = null;
    await _connectedSub?.cancel();
    _connectedSub = null;
    await _disconnectedSub?.cancel();
    _disconnectedSub = null;
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    await _onlineMsgSub?.cancel();
    _onlineMsgSub = null;
    await _onlineTypingSub?.cancel();
    _onlineTypingSub = null;
    await _onlineAckSub?.cancel();
    _onlineAckSub = null;
    await _onlineVoiceSub?.cancel();
    _onlineVoiceSub = null;
    await _onlinePresenceSub?.cancel();
    _onlinePresenceSub = null;
    _beaconTimeoutTimer?.cancel();
    _beaconTimeoutTimer = null;
    for (final t in _vanishTimers.values) {
      t.cancel();
    }
    _vanishTimers.clear();
    if (_simRadioChannel != null) {
      await Supabase.instance.client.removeChannel(_simRadioChannel!);
      _simRadioChannel = null;
    }
    _beaconService.stopBeaconing();
    await _onlineTransport.disconnect();

    await voiceBloc.unbindVoiceStreams();
    await voiceBloc.close();

    await _exprStateSub?.cancel();
    _exprStateSub = null;
    await _onlineExprSub?.cancel();
    _onlineExprSub = null;
    await expressionBloc.shutdown();
    await expressionBloc.close();
    return super.close();
  }
}
