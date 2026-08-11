// Walkie-talkie voice capture + playback service.
//
// Capture pipeline:
//   flutter_sound recorder → raw 8 kHz mono PCM16 stream → chunker → codec
//                                                       → capturedFrames sink
//
// Playback pipeline:
//   incoming VoiceFramePayload → jitter buffer
//   20 ms tick → buffer.pop() → codec.decode → flutter_sound player
//
// Half-duplex from the service's point of view: only one capture session can
// be active at a time, and `startCapture` will abort if a peer's voice is
// being played back (caller is responsible for not starting in that state —
// the BLoC enforces this; we don't here, to keep the service simple).

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter_sound/flutter_sound.dart';

import '../codec/voice_codec.dart';
import '../protocol/voice_envelope.dart';
import 'jitter_buffer.dart';

class VoiceService {
  static const _kSampleRate = 8000;
  static const _kPlaybackTickMs = 20; // matches codec frame size

  FlutterSoundRecorder? _recorder;
  FlutterSoundPlayer? _player;

  /// Encoder for the active capture session; allocated in [startCapture].
  VoiceCodecImpl? _encoder;

  /// Decoders, keyed by session id. We hold one decoder per remote session so
  /// resampling and ADPCM state survive across the lifetime of a PTT session.
  final Map<String, VoiceCodecImpl> _decoders = {};

  /// Raw PCM coming back from the recorder. Accumulates until we have a full
  /// codec frame, then we encode and emit.
  StreamSubscription<Uint8List>? _pcmSub;
  StreamController<Uint8List>? _pcmSinkController;
  final BytesBuilder _captureBuffer = BytesBuilder(copy: false);

  /// Encoded frames ready for transmission. Subscribed to by ChatBloc.
  final _capturedFrames = StreamController<Uint8List>.broadcast();
  Stream<Uint8List> get capturedFrames => _capturedFrames.stream;

  /// VU level (RMS 0..1) of the local mic. Subscribed to by ChatBloc.
  final _localVuLevel = StreamController<double>.broadcast();
  Stream<double> get localVuLevel => _localVuLevel.stream;

  /// Active jitter buffer for incoming voice.
  final JitterBuffer _jitter = JitterBuffer();
  Timer? _playbackTimer;
  bool _playerReady = false;
  bool _disposed = false;

  bool get isCapturing => _encoder != null;

  // ─── Initialization ────────────────────────────────────────────────────────

  /// Lazily open the recorder + player. Idempotent; cheap to call.
  Future<void> _ensureOpen() async {
    if (_disposed) return;
    _recorder ??= FlutterSoundRecorder();
    _player ??= FlutterSoundPlayer();

    if (!_recorder!.isStopped && !_recorder!.isPaused) {
      // Already running — fine.
    }
    if (_recorder!.isStopped) {
      try {
        await _recorder!.openRecorder();
      } catch (e, st) {
        developer.log('openRecorder failed',
            name: 'VoiceService', error: e, stackTrace: st);
        rethrow;
      }
    }
    if (!_playerReady) {
      try {
        await _player!.openPlayer();
        _playerReady = true;
      } catch (e, st) {
        developer.log('openPlayer failed',
            name: 'VoiceService', error: e, stackTrace: st);
        rethrow;
      }
    }
  }

  // ─── Capture ───────────────────────────────────────────────────────────────

  /// Start streaming captured + encoded voice frames on [capturedFrames].
  Future<void> startCapture(VoiceCodec codec) async {
    if (_disposed) return;
    if (_encoder != null) {
      await stopCapture();
    }
    await _ensureOpen();

    final encoder = VoiceCodecImpl.create(codec);
    encoder.reset();
    _encoder = encoder;
    _captureBuffer.clear();

    final controller = StreamController<Uint8List>();
    _pcmSinkController = controller;
    _pcmSub = controller.stream.listen(_onPcmChunk, onError: (e, st) {
      developer.log('PCM stream error',
          name: 'VoiceService', error: e, stackTrace: st);
    });

    try {
      await _recorder!.startRecorder(
        toStream: controller.sink,
        codec: Codec.pcm16,
        sampleRate: _kSampleRate,
        numChannels: 1,
        // Using standard mic instead of voice_communication to prevent crashes on older MTK devices
        audioSource: AudioSource.microphone,
      );
    } catch (e, st) {
      developer.log('startRecorder failed',
          name: 'VoiceService', error: e, stackTrace: st);
      await stopCapture();
      rethrow;
    }
  }

  Future<void> stopCapture() async {
    final encoder = _encoder;
    _encoder = null;
    _captureBuffer.clear();

    final r = _recorder;
    if (r != null && !r.isStopped) {
      try {
        await r.stopRecorder();
      } catch (e) {
        developer.log('stopRecorder failed', name: 'VoiceService', error: e);
      }
    }
    await _pcmSub?.cancel();
    _pcmSub = null;
    await _pcmSinkController?.close();
    _pcmSinkController = null;
    encoder?.reset();
  }

  void _onPcmChunk(Uint8List chunk) {
    final encoder = _encoder;
    if (encoder == null) return;
    _captureBuffer.add(chunk);

    // Codec wants PCM16 at its own sample rate. We always capture 8 kHz; for
    // 4 kHz codecs we downsample before each frame is sliced off.
    final bytesPerFrame = encoder.frameSamples *
        (encoder.sampleRate == 4000 ? 4 : 2); // 4 = 2 bytes/sample * 2 (downsample)

    while (_captureBuffer.length >= bytesPerFrame) {
      // Drain bytesPerFrame off the front.
      final all = _captureBuffer.toBytes();
      final frameBytes = Uint8List.sublistView(all, 0, bytesPerFrame);
      final rest = Uint8List.sublistView(all, bytesPerFrame);
      _captureBuffer
        ..clear()
        ..add(rest);

      // PCM16 LE → Int16List.
      final pcm = Int16List.view(
        frameBytes.buffer, frameBytes.offsetInBytes, frameBytes.lengthInBytes ~/ 2);

      final inputForCodec = encoder.sampleRate == 4000
          ? downsample8kTo4k(pcm)
          : Int16List.fromList(pcm);

      // VU on the 8 kHz capture (more samples = smoother level).
      if (_localVuLevel.hasListener) {
        _localVuLevel.add(pcm16Rms(pcm));
      }

      try {
        final encoded = encoder.encode(inputForCodec);
        _capturedFrames.add(encoded);
      } catch (e, st) {
        developer.log('encode failed',
            name: 'VoiceService', error: e, stackTrace: st);
      }
    }
  }

  // ─── Playback ─────────────────────────────────────────────────────────────

  /// Hand a decrypted voice envelope to the playback pipeline. Returns
  /// immediately; frames are consumed by the playback timer at 20 ms intervals.
  void onIncomingFrame(VoiceFramePayload payload) {
    if (_disposed) return;
    // Lazy: open player on first incoming frame.
    _ensureOpen().then((_) => _ensurePlaybackStarted());
    _jitter.add(payload);
  }

  /// Stop playback, flush the buffer, forget the session. Call on `voiceEnd`
  /// or watchdog timeout from the BLoC.
  Future<void> stopPlayback() async {
    _playbackTimer?.cancel();
    _playbackTimer = null;
    _jitter.reset();
    _decoders.clear();
    
    final p = _player;
    if (p != null && !p.isStopped) {
      try {
        // Safe Teardown Sequence:
        // flutter_sound's TauEngine will SIGSEGV if stopPlayer() is called while 
        // the native AudioTrack is restarting from an underrun.
        // We feed 4096 bytes (256ms) of absolute silence to fill the C++ buffer,
        // preventing any underrun. We then wait a brief moment for the FeedThread
        // to finish its `write()` and block. Then we can safely stop the player.
        p.feedUint8FromStream(Uint8List(4096));
        await Future.delayed(const Duration(milliseconds: 50));
        await p.stopPlayer();
      } catch (_) {}
    }
    _playerStreamStarted = false;
    _playerStreamReady = false;
  }

  // True once startPlayerFromStream has been called (prevents double-start).
  bool _playerStreamStarted = false;
  // True only after startPlayerFromStream completes successfully — guards
  // feedUint8FromStream calls so we never feed audio to an unready player.
  bool _playerStreamReady = false;

  void _ensurePlaybackStarted() {
    if (_disposed || _playbackTimer != null) return;
    
    final p = _player;
    if (p == null || !_playerReady) return;

    if (!_playerStreamStarted) {
      _playerStreamStarted = true;
      () async {
        try {
          // 4 KB buffer ≈ 256 ms at 8 kHz mono PCM16 — comfortably above the
          // 20 ms playback tick, well below noticeable latency.
          await p.startPlayerFromStream(
            codec: Codec.pcm16,
            sampleRate: _kSampleRate,
            numChannels: 1,
            interleaved: true,
            bufferSize: 4096, 
          );
          _playerStreamReady = true;
        } catch (e, st) {
          _playerStreamStarted = false;
          developer.log('startPlayerFromStream failed',
              name: 'VoiceService', error: e, stackTrace: st);
        }
      }();
    }

    _playbackTimer = Timer.periodic(
      const Duration(milliseconds: _kPlaybackTickMs),
      (_) => _pumpPlayback(),
    );
  }

  void _pumpPlayback() {
    // Don't drain jitter buffer until startPlayerFromStream has completed —
    // frames popped before then are silently dropped with no way to re-queue.
    final p = _player;
    if (p == null || !_playerStreamReady) return;

    final frame = _jitter.pop();
    if (frame == null) return;
    if (frame.kind != VoiceKind.frame || frame.body.isEmpty) return;

    final decoder = _decoders.putIfAbsent(
      frame.sessionId,
      () => VoiceCodecImpl.create(frame.codec)..reset(),
    );

    Int16List decoded;
    try {
      decoded = decoder.decode(frame.body);
    } catch (e) {
      developer.log('decode failed', name: 'VoiceService', error: e);
      return;
    }

    // Upsample 4 kHz back to 8 kHz so the player runs at a single rate.
    final pcm = decoder.sampleRate == 4000 ? upsample4kTo8k(decoded) : decoded;

    final bytes = Uint8List.view(pcm.buffer, pcm.offsetInBytes, pcm.lengthInBytes);
    // Fire-and-forget; flutter_sound applies its own back-pressure.
    unawaited(() async {
      try {
        await p.feedUint8FromStream(bytes);
      } catch (e) {
        developer.log('feedUint8FromStream failed',
            name: 'VoiceService', error: e);
      }
    }());
  }

  // ─── Lifecycle ─────────────────────────────────────────────────────────────

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stopCapture();
    await stopPlayback();
    await _capturedFrames.close();
    await _localVuLevel.close();
    try { await _recorder?.closeRecorder(); } catch (_) {}
    try { await _player?.closePlayer(); } catch (_) {}
    _recorder = null;
    _player = null;
    _playerReady = false;
  }
}
