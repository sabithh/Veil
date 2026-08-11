// Veil VoiceBloc
// Owns all Walkie-Talkie PTT logic extracted from ChatBloc.
// ChatBloc delegates voice events here and listens to voice state changes.

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../pairing/models/friend_config.dart';
import '../../voice/codec/voice_codec.dart';
import '../../voice/protocol/voice_envelope.dart';
import '../../voice/services/voice_service.dart';

// ─── Events ────────────────────────────────────────────────────────────────────

abstract class VoiceEvent extends Equatable {
  const VoiceEvent();
  @override
  List<Object?> get props => [];
}

/// User pressed and is holding the mic button.
class VoicePressDown extends VoiceEvent {
  const VoicePressDown();
}

/// User released the mic button.
class VoicePressUp extends VoiceEvent {
  const VoicePressUp();
}

/// VoiceService produced a fresh encoded audio frame.
class VoiceLocalFrameCaptured extends VoiceEvent {
  final Uint8List encodedAudio;
  const VoiceLocalFrameCaptured(this.encodedAudio);
}

/// A decrypted incoming voice frame arrived from any transport.
class VoiceRemoteFrameReceived extends VoiceEvent {
  final VoiceFramePayload payload;
  final String fromId;
  const VoiceRemoteFrameReceived(this.payload, this.fromId);
}

/// No frames received from remote peer within the idle window.
class VoiceRemoteIdleTimeout extends VoiceEvent {
  const VoiceRemoteIdleTimeout();
}

/// Throttled VU level from the local mic.
class VoiceVuLevelChanged extends VoiceEvent {
  final double level;
  const VoiceVuLevelChanged(this.level);
}

/// Transport mode changed — affects codec selection.
class VoiceTransportChanged extends VoiceEvent {
  final bool isOnline;
  final bool hasLoraBacking;
  const VoiceTransportChanged({required this.isOnline, required this.hasLoraBacking});
}

/// Mic permission result resolved externally (e.g. from ChatBloc on app start).
class VoiceMicPermissionGranted extends VoiceEvent {
  final bool granted;
  const VoiceMicPermissionGranted({required this.granted});
  @override
  List<Object?> get props => [granted];
}

// ─── States ────────────────────────────────────────────────────────────────────

class VoiceState extends Equatable {
  /// Our PTT is being held.
  final bool isTransmitting;

  /// Friend's PTT is active.
  final bool remoteTalking;

  /// Voice session id of the active remote PTT.
  final String? remoteSessionId;

  /// Local mic RMS (0..1).
  final double localVuLevel;

  /// Null = never asked, true = granted, false = denied.
  final bool? micPermissionGranted;

  const VoiceState({
    this.isTransmitting = false,
    this.remoteTalking = false,
    this.remoteSessionId,
    this.localVuLevel = 0,
    this.micPermissionGranted,
  });

  VoiceState copyWith({
    bool? isTransmitting,
    bool? remoteTalking,
    String? remoteSessionId,
    bool clearRemoteSessionId = false,
    double? localVuLevel,
    bool? micPermissionGranted,
  }) =>
      VoiceState(
        isTransmitting: isTransmitting ?? this.isTransmitting,
        remoteTalking: remoteTalking ?? this.remoteTalking,
        remoteSessionId: clearRemoteSessionId
            ? null
            : (remoteSessionId ?? this.remoteSessionId),
        localVuLevel: localVuLevel ?? this.localVuLevel,
        micPermissionGranted: micPermissionGranted ?? this.micPermissionGranted,
      );

  @override
  List<Object?> get props => [
        isTransmitting,
        remoteTalking,
        remoteSessionId,
        localVuLevel,
        micPermissionGranted,
      ];
}

// ─── BLoC ──────────────────────────────────────────────────────────────────────

/// Idle window before we assume the remote peer crashed and tear down their
/// "is talking" indicator. Matches the worst-case LoRa half-duplex gap.
const Duration _kRemotePttIdleWindow = Duration(milliseconds: 1500);

/// Throttle VU updates so the BLoC isn't doing 50 emits/sec.
const Duration _kVuThrottle = Duration(milliseconds: 100);

class VoiceBloc extends Bloc<VoiceEvent, VoiceState> {
  final VoiceService _voice;

  FriendConfig? _friend;
  bool _isOnline = true;
  bool _hasLoraBacking = false;

  // ── Subscriptions ────────────────────────────────────────────────────────────
  StreamSubscription<Uint8List>? _capturedSub;
  StreamSubscription<double>? _vuSub;

  // ── Voice session tracking ───────────────────────────────────────────────────
  String? _localSessionId;
  int _localSeq = 0;
  VoiceCodec _localCodec = VoiceCodec.muLaw;
  Timer? _remotePttIdleTimer;
  DateTime? _lastVuEmittedAt;

  // ── Broadcast callback (set by ChatBloc) ─────────────────────────────────────
  /// ChatBloc wires this up so VoiceBloc can fire voice packets on the
  /// radio/online transports without directly depending on them.
  Future<void> Function(VoiceFramePayload payload, bool isOnline)? onBroadcast;

  VoiceBloc({required VoiceService voice})
      : _voice = voice,
        super(const VoiceState()) {
    on<VoicePressDown>(_onPressDown);
    on<VoicePressUp>(_onPressUp);
    on<VoiceLocalFrameCaptured>(_onLocalFrame);
    on<VoiceRemoteFrameReceived>(_onRemoteFrame);
    on<VoiceRemoteIdleTimeout>(_onIdleTimeout);
    on<VoiceVuLevelChanged>(_onVuLevel);
    on<VoiceTransportChanged>(_onTransportChanged);
    on<VoiceMicPermissionGranted>(
      (e, emit) => emit(state.copyWith(micPermissionGranted: e.granted)),
    );
  }

  // ─── Public API ──────────────────────────────────────────────────────────────

  /// Called by ChatBloc when the friend / transport context changes.
  void configure({
    required FriendConfig friend,
    required bool isOnline,
    required bool hasLoraBacking,
  }) {
    _friend = friend;
    _isOnline = isOnline;
    _hasLoraBacking = hasLoraBacking;
  }

  /// Start listening to VoiceService streams. Call once after configure().
  void bindVoiceStreams() {
    _capturedSub?.cancel();
    _vuSub?.cancel();
    _capturedSub = _voice.capturedFrames.listen((encoded) {
      add(VoiceLocalFrameCaptured(encoded));
    });
    _vuSub = _voice.localVuLevel.listen((level) {
      final now = DateTime.now();
      if (_lastVuEmittedAt != null &&
          now.difference(_lastVuEmittedAt!) < _kVuThrottle) { return; }
      _lastVuEmittedAt = now;
      add(VoiceVuLevelChanged(level));
    });
  }

  /// Stop listening to VoiceService streams and clean up voice state.
  Future<void> unbindVoiceStreams() async {
    await _capturedSub?.cancel();
    _capturedSub = null;
    await _vuSub?.cancel();
    _vuSub = null;
    _remotePttIdleTimer?.cancel();
    _remotePttIdleTimer = null;
    await _voice.stopCapture();
    await _voice.stopPlayback();
    _localSessionId = null;
    _localSeq = 0;
    _lastVuEmittedAt = null;
  }

  // ─── Event Handlers ──────────────────────────────────────────────────────────

  Future<void> _onPressDown(
      VoicePressDown event, Emitter<VoiceState> emit) async {
    if (state.remoteTalking || state.isTransmitting) return;
    if (_friend == null) return;

    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      emit(state.copyWith(micPermissionGranted: false));
      return;
    }
    if (state.micPermissionGranted != true) {
      emit(state.copyWith(micPermissionGranted: true));
    }

    final codec = _pickCodec();
    _localCodec = codec;
    _localSessionId = newVoiceSessionId();
    _localSeq = 0;

    emit(state.copyWith(isTransmitting: true));

    final startPayload = VoiceFramePayload(
      sessionId: _localSessionId!,
      seq: 0,
      codec: codec,
      sampleRate: codec == VoiceCodec.adpcm4 ? 4000 : 8000,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      kind: VoiceKind.start,
      body: Uint8List(0),
    );
    await onBroadcast?.call(startPayload, _isOnline);

    try {
      await _voice.startCapture(codec);
    } catch (e, st) {
      developer.log('Voice startCapture failed', name: 'VoiceBloc', error: e, stackTrace: st);
      emit(state.copyWith(isTransmitting: false));
      _localSessionId = null;
    }
  }

  Future<void> _onPressUp(
      VoicePressUp event, Emitter<VoiceState> emit) async {
    final sid = _localSessionId;
    _localSessionId = null;
    emit(state.copyWith(isTransmitting: false, localVuLevel: 0));

    try {
      await _voice.stopCapture();
    } catch (e, st) {
      developer.log('Voice stopCapture failed', name: 'VoiceBloc', error: e, stackTrace: st);
    }

    if (sid == null) return;
    final endPayload = VoiceFramePayload(
      sessionId: sid,
      seq: _localSeq + 1,
      codec: _localCodec,
      sampleRate: _localCodec == VoiceCodec.adpcm4 ? 4000 : 8000,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      kind: VoiceKind.end,
      body: Uint8List(0),
    );
    await onBroadcast?.call(endPayload, _isOnline);
  }

  Future<void> _onLocalFrame(
      VoiceLocalFrameCaptured event, Emitter<VoiceState> emit) async {
    final sid = _localSessionId;
    if (sid == null) return;

    final payload = VoiceFramePayload(
      sessionId: sid,
      seq: ++_localSeq,
      codec: _localCodec,
      sampleRate: _localCodec == VoiceCodec.adpcm4 ? 4000 : 8000,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      kind: VoiceKind.frame,
      body: event.encodedAudio,
    );
    await onBroadcast?.call(payload, _isOnline);
  }

  Future<void> _onRemoteFrame(
      VoiceRemoteFrameReceived event, Emitter<VoiceState> emit) async {
    if (_friend == null || event.fromId != _friend!.friendId) return;
    final p = event.payload;

    // Tie-break simultaneous PTT by sessionId (lexical).
    if (state.isTransmitting && p.kind == VoiceKind.start) {
      if (p.sessionId.compareTo(_localSessionId ?? '') > 0) {
        await _voice.stopCapture();
        _localSessionId = null;
      } else {
        return;
      }
    }

    switch (p.kind) {
      case VoiceKind.start:
        _voice.onIncomingFrame(p);
        _armIdleWatchdog();
        emit(state.copyWith(
          remoteTalking: true,
          remoteSessionId: p.sessionId,
          isTransmitting: false,
        ));
      case VoiceKind.frame:
        _voice.onIncomingFrame(p);
        _armIdleWatchdog();
        if (!state.remoteTalking || state.remoteSessionId != p.sessionId) {
          emit(state.copyWith(remoteTalking: true, remoteSessionId: p.sessionId));
        }
      case VoiceKind.end:
        _remotePttIdleTimer?.cancel();
        _remotePttIdleTimer = null;
        await _voice.stopPlayback();
        emit(state.copyWith(remoteTalking: false, clearRemoteSessionId: true));
    }
  }

  Future<void> _onIdleTimeout(
      VoiceRemoteIdleTimeout event, Emitter<VoiceState> emit) async {
    _remotePttIdleTimer = null;
    if (!state.remoteTalking) return;
    await _voice.stopPlayback();
    emit(state.copyWith(remoteTalking: false, clearRemoteSessionId: true));
  }

  void _onVuLevel(VoiceVuLevelChanged event, Emitter<VoiceState> emit) {
    if (!state.isTransmitting) return;
    emit(state.copyWith(localVuLevel: event.level));
  }

  void _onTransportChanged(VoiceTransportChanged event, Emitter<VoiceState> emit) {
    _isOnline = event.isOnline;
    _hasLoraBacking = event.hasLoraBacking;
  }

  // ─── Private ─────────────────────────────────────────────────────────────────

  VoiceCodec _pickCodec() {
    if (_isOnline) return VoiceCodec.muLaw;
    if (_hasLoraBacking) return VoiceCodec.adpcm4;
    return VoiceCodec.muLaw;
  }

  void _armIdleWatchdog() {
    _remotePttIdleTimer?.cancel();
    _remotePttIdleTimer = Timer(_kRemotePttIdleWindow, () {
      add(const VoiceRemoteIdleTimeout());
    });
  }

  @override
  Future<void> close() async {
    await unbindVoiceStreams();
    return super.close();
  }
}
