// Tiny low-latency jitter buffer for voice frames.
//
// Walkie-talkie voice prioritizes latency over correctness: we'd rather drop a
// late frame than wait for it. This buffer therefore:
//
//   - Holds up to [capacity] frames in seq order (SplayTreeMap by seq).
//   - On consume, pops the smallest seq if present, else returns null (= play
//     silence). It never blocks.
//   - Drops any incoming frame with seq <= last-consumed seq (replay / late).
//   - Drops the oldest frame on overflow (sender overrun).
//   - Flushes and resets when [reset] is called (new session).

import 'dart:collection';

import '../protocol/voice_envelope.dart';

class JitterBuffer {
  final int capacity;
  final SplayTreeMap<int, VoiceFramePayload> _buf = SplayTreeMap<int, VoiceFramePayload>();

  /// Last seq we returned from [pop]. -1 before any consume.
  int _lastPopped = -1;

  /// Active session this buffer is tracking. New sessions flush state.
  String? _sessionId;

  JitterBuffer({this.capacity = 25});

  int get length => _buf.length;
  String? get sessionId => _sessionId;
  int get lastPoppedSeq => _lastPopped;

  /// Add a frame to the buffer. Returns true if accepted, false if dropped.
  bool add(VoiceFramePayload frame) {
    if (_sessionId != null && frame.sessionId != _sessionId) {
      // New session — flush everything and adopt.
      reset();
    }
    _sessionId = frame.sessionId;

    if (frame.seq <= _lastPopped) return false; // late / replay
    if (_buf.containsKey(frame.seq)) return false; // duplicate

    if (_buf.length >= capacity) {
      // Overflow: drop the oldest entry. Better to lose history than future.
      _buf.remove(_buf.firstKey());
    }
    _buf[frame.seq] = frame;
    return true;
  }

  /// Pop the next frame in seq order, or null if buffer is empty.
  VoiceFramePayload? pop() {
    if (_buf.isEmpty) return null;
    final first = _buf.firstKey()!;
    final frame = _buf.remove(first);
    if (frame != null) _lastPopped = frame.seq;
    return frame;
  }

  /// Discard everything and forget the current session.
  void reset() {
    _buf.clear();
    _lastPopped = -1;
    _sessionId = null;
  }
}
