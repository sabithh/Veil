// Veil ExpressionBloc
// Owns all facial expression monitoring logic, extracted from ChatBloc.
// ChatBloc delegates expression events here and listens to state changes.
// Follows the same ownership pattern as VoiceBloc.

import 'dart:async';
import 'dart:developer' as developer;
import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../pairing/models/friend_config.dart';
import '../models/expression_model.dart';
import '../services/expression_service.dart';

// ─── Events ────────────────────────────────────────────────────────────────────

abstract class ExpressionEvent extends Equatable {
  const ExpressionEvent();
  @override
  List<Object?> get props => [];
}

/// User tapped the expression toggle button in the chat AppBar.
class ExpressionToggleRequested extends ExpressionEvent {
  const ExpressionToggleRequested();
}

/// ExpressionService detected a new expression from the local camera.
class _ExpressionDetected extends ExpressionEvent {
  final ExpressionSnapshot snapshot;
  const _ExpressionDetected(this.snapshot);
}

/// A friend's expression arrived from the online transport (already decrypted).
class ExpressionRemoteReceived extends ExpressionEvent {
  final Expression expression;
  final String fromId;
  const ExpressionRemoteReceived(this.expression, this.fromId);
  @override
  List<Object?> get props => [expression, fromId];
}

/// Friend turned off their expression monitoring.
class ExpressionRemoteCleared extends ExpressionEvent {
  const ExpressionRemoteCleared();
}

/// Camera error occurred.
class _ExpressionCameraError extends ExpressionEvent {
  final String message;
  const _ExpressionCameraError(this.message);
}

// ─── State ──────────────────────────────────────────────────────────────────────

class ExpressionState extends Equatable {
  /// Local camera is active and monitoring expressions.
  final bool isMonitoring;

  /// Latest detected expression from the local camera.
  final Expression? localExpression;

  /// Confidence of the latest detection (0..1).
  final double localConfidence;

  /// Expression received from the friend.
  final Expression? friendExpression;

  /// Null = never asked, true = granted, false = denied.
  final bool? cameraPermissionGranted;

  const ExpressionState({
    this.isMonitoring = false,
    this.localExpression,
    this.localConfidence = 0,
    this.friendExpression,
    this.cameraPermissionGranted,
  });

  ExpressionState copyWith({
    bool? isMonitoring,
    Expression? localExpression,
    bool clearLocalExpression = false,
    double? localConfidence,
    Expression? friendExpression,
    bool clearFriendExpression = false,
    bool? cameraPermissionGranted,
  }) =>
      ExpressionState(
        isMonitoring: isMonitoring ?? this.isMonitoring,
        localExpression: clearLocalExpression
            ? null
            : (localExpression ?? this.localExpression),
        localConfidence: localConfidence ?? this.localConfidence,
        friendExpression: clearFriendExpression
            ? null
            : (friendExpression ?? this.friendExpression),
        cameraPermissionGranted:
            cameraPermissionGranted ?? this.cameraPermissionGranted,
      );

  @override
  List<Object?> get props => [
        isMonitoring,
        localExpression,
        localConfidence,
        friendExpression,
        cameraPermissionGranted,
      ];
}

// ─── BLoC ──────────────────────────────────────────────────────────────────────

/// Only broadcast when the expression actually changes (not every frame).
const Duration _kDebounceDuration = Duration(milliseconds: 500);

class ExpressionBloc extends Bloc<ExpressionEvent, ExpressionState> {
  final ExpressionService _service;

  FriendConfig? _friend;
  bool _isOnline = true;

  // ── Camera ──────────────────────────────────────────────────────────────────
  CameraController? _cameraCtrl;
  List<CameraDescription>? _cameras;

  // ── Subscriptions ────────────────────────────────────────────────────────────
  StreamSubscription<ExpressionSnapshot>? _expressionSub;

  // ── Broadcast callback (set by ChatBloc) ────────────────────────────────────
  /// ChatBloc wires this up so ExpressionBloc can send expression labels
  /// on the online transport without directly depending on it.
  Future<void> Function(Expression expression)? onBroadcast;

  /// Called when the user stops monitoring (so ChatBloc can send a "cleared"
  /// frame to the friend).
  Future<void> Function()? onCleared;

  // ── Debounce ─────────────────────────────────────────────────────────────────
  Expression? _lastBroadcastedExpression;
  Timer? _debounceTimer;

  ExpressionBloc({required ExpressionService service})
      : _service = service,
        super(const ExpressionState()) {
    on<ExpressionToggleRequested>(_onToggle);
    on<_ExpressionDetected>(_onDetected);
    on<ExpressionRemoteReceived>(_onRemoteReceived);
    on<ExpressionRemoteCleared>(_onRemoteCleared);
    on<_ExpressionCameraError>(_onCameraError);
  }

  /// The active camera controller, exposed so the UI can optionally show
  /// a mini camera preview.
  CameraController? get cameraController => _cameraCtrl;

  // ─── Public API ──────────────────────────────────────────────────────────────

  /// Called by ChatBloc when the friend / transport context changes.
  void configure({
    required FriendConfig friend,
    required bool isOnline,
  }) {
    _friend = friend;
    _isOnline = isOnline;
  }

  // ─── Event Handlers ──────────────────────────────────────────────────────────

  Future<void> _onToggle(
      ExpressionToggleRequested event, Emitter<ExpressionState> emit) async {
    if (state.isMonitoring) {
      await _stopMonitoring(emit);
    } else {
      await _startMonitoring(emit);
    }
  }

  Future<void> _startMonitoring(Emitter<ExpressionState> emit) async {
    if (!_isOnline) {
      developer.log('Expression monitoring is only available in online mode',
          name: 'ExpressionBloc');
      return;
    }

    // Request camera permission
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      emit(state.copyWith(cameraPermissionGranted: false));
      return;
    }
    if (state.cameraPermissionGranted != true) {
      emit(state.copyWith(cameraPermissionGranted: true));
    }

    // Initialize the TFLite model
    await _service.initialize();

    // Find the front camera
    try {
      _cameras ??= await availableCameras();
      final frontCamera = _cameras!.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras!.first,
      );

      _cameraCtrl = CameraController(
        frontCamera,
        ResolutionPreset.low, // Low resolution saves battery
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraCtrl!.initialize();

      // Start streaming camera frames to the expression service
      await _cameraCtrl!.startImageStream((CameraImage image) {
        _service.processFrame(image);
      });

      // Listen to expression results
      _expressionSub?.cancel();
      _expressionSub = _service.expressionStream.listen((snapshot) {
        add(_ExpressionDetected(snapshot));
      });

      emit(state.copyWith(isMonitoring: true));
    } catch (e, st) {
      developer.log(
        'Failed to start camera for expression monitoring',
        name: 'ExpressionBloc',
        error: e,
        stackTrace: st,
      );
      add(_ExpressionCameraError(e.toString()));
    }
  }

  Future<void> _stopMonitoring(Emitter<ExpressionState> emit) async {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _lastBroadcastedExpression = null;

    _expressionSub?.cancel();
    _expressionSub = null;

    try {
      if (_cameraCtrl != null && _cameraCtrl!.value.isStreamingImages) {
        await _cameraCtrl!.stopImageStream();
      }
      await _cameraCtrl?.dispose();
    } catch (e, st) {
      developer.log(
        'Error stopping camera',
        name: 'ExpressionBloc',
        error: e,
        stackTrace: st,
      );
    }
    _cameraCtrl = null;

    // Notify friend that we stopped
    await onCleared?.call();

    emit(state.copyWith(
      isMonitoring: false,
      clearLocalExpression: true,
      localConfidence: 0,
    ));
  }

  void _onDetected(
      _ExpressionDetected event, Emitter<ExpressionState> emit) {
    final snapshot = event.snapshot;
    emit(state.copyWith(
      localExpression: snapshot.expression,
      localConfidence: snapshot.confidence,
    ));

    // Only broadcast to friend when expression changes (debounced)
    if (snapshot.expression != _lastBroadcastedExpression &&
        snapshot.expression != Expression.none) {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(_kDebounceDuration, () {
        _lastBroadcastedExpression = snapshot.expression;
        onBroadcast?.call(snapshot.expression);
      });
    }
  }

  void _onRemoteReceived(
      ExpressionRemoteReceived event, Emitter<ExpressionState> emit) {
    if (_friend == null || event.fromId != _friend!.friendId) return;
    emit(state.copyWith(friendExpression: event.expression));
  }

  void _onRemoteCleared(
      ExpressionRemoteCleared event, Emitter<ExpressionState> emit) {
    emit(state.copyWith(clearFriendExpression: true));
  }

  void _onCameraError(
      _ExpressionCameraError event, Emitter<ExpressionState> emit) {
    emit(state.copyWith(
      isMonitoring: false,
      clearLocalExpression: true,
    ));
  }

  // ─── Cleanup ─────────────────────────────────────────────────────────────────

  /// Stop monitoring and release all resources. Call when leaving chat.
  Future<void> shutdown() async {
    _debounceTimer?.cancel();
    _expressionSub?.cancel();
    _expressionSub = null;
    try {
      if (_cameraCtrl != null && _cameraCtrl!.value.isStreamingImages) {
        await _cameraCtrl!.stopImageStream();
      }
      await _cameraCtrl?.dispose();
    } catch (_) {}
    _cameraCtrl = null;
    _lastBroadcastedExpression = null;
  }

  @override
  Future<void> close() async {
    await shutdown();
    return super.close();
  }
}
