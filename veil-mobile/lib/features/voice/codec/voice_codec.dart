// Voice codecs for Veil walkie-talkie.
//
// Pure-Dart implementations of two narrow-band speech codecs:
//   - µ-law (G.711)  : 8 kHz mono, 8-bit per sample → 64 kbps. 2:1 vs PCM16.
//   - IMA ADPCM      : 4-bit per sample → ~4:1 vs PCM16. Speech-quality.
//
// The codec layer always takes PCM16 mono at the codec's nominal sample rate.
// For `adpcm4`, callers can either pre-downsample 8 kHz capture by averaging
// pairs of samples, or use the static `Int16List downsample8kTo4k(Int16List)`
// helper here.
//
// Opus is intentionally not implemented yet — there is no maintained Flutter
// binding today. The `VoiceCodec` enum reserves a slot so the wire format
// stays stable when we add it.

import 'dart:math' as math;
import 'dart:typed_data';

enum VoiceCodec {
  muLaw,   // 0 — 8 kHz mono, 8-bit, 64 kbps
  adpcm8,  // 1 — 8 kHz mono, 4-bit, 32 kbps
  adpcm4,  // 2 — 4 kHz mono, 4-bit, 16 kbps (LoRa default)
  opus,    // 3 — reserved
}

/// Stateless encoder/decoder for a single voice codec.
///
/// ADPCM implementations carry per-stream state (predictor + step index), so
/// callers must allocate one impl per direction and reuse it across the whole
/// PTT session.
abstract class VoiceCodecImpl {
  VoiceCodec get codec;
  int get sampleRate;
  int get frameSamples; // canonical frame size: 20 ms at the codec sample rate

  Uint8List encode(Int16List pcm);
  Int16List decode(Uint8List frame);

  /// Reset any per-stream state. Call at the start of every new PTT session.
  void reset();

  static VoiceCodecImpl create(VoiceCodec codec) {
    switch (codec) {
      case VoiceCodec.muLaw:  return MuLawCodec();
      case VoiceCodec.adpcm8: return AdpcmCodec(sampleRate: 8000);
      case VoiceCodec.adpcm4: return AdpcmCodec(sampleRate: 4000);
      case VoiceCodec.opus:
        throw UnimplementedError('Opus codec not yet available');
    }
  }
}

// ─── µ-law (G.711) ──────────────────────────────────────────────────────────
//
// Standard ITU-T G.711 µ-law companding. Pure transform, no state.

class MuLawCodec extends VoiceCodecImpl {
  static const int _bias = 0x84;
  static const int _clip = 32635;

  @override
  VoiceCodec get codec => VoiceCodec.muLaw;
  @override
  int get sampleRate => 8000;
  @override
  int get frameSamples => 160; // 20 ms at 8 kHz

  @override
  void reset() {}

  @override
  Uint8List encode(Int16List pcm) {
    final out = Uint8List(pcm.length);
    for (var i = 0; i < pcm.length; i++) {
      out[i] = _linearToMuLaw(pcm[i]);
    }
    return out;
  }

  @override
  Int16List decode(Uint8List frame) {
    final out = Int16List(frame.length);
    for (var i = 0; i < frame.length; i++) {
      out[i] = _muLawToLinear(frame[i]);
    }
    return out;
  }

  static int _linearToMuLaw(int sample) {
    int sign = 0;
    if (sample < 0) {
      sample = -sample;
      sign = 0x80;
    }
    if (sample > _clip) sample = _clip;
    sample += _bias;

    int exponent = 7;
    for (var mask = 0x4000; (sample & mask) == 0 && exponent > 0; mask >>= 1) {
      exponent--;
    }
    final mantissa = (sample >> (exponent + 3)) & 0x0F;
    final muLaw = ~(sign | (exponent << 4) | mantissa) & 0xFF;
    return muLaw;
  }

  static int _muLawToLinear(int muLaw) {
    muLaw = ~muLaw & 0xFF;
    final sign = muLaw & 0x80;
    final exponent = (muLaw >> 4) & 0x07;
    final mantissa = muLaw & 0x0F;
    var sample = ((mantissa << 3) + _bias) << exponent;
    sample -= _bias;
    return sign != 0 ? -sample : sample;
  }
}

// ─── IMA ADPCM ──────────────────────────────────────────────────────────────
//
// 4-bit ADPCM as specified by IMA (DVI4). Carries 2-word state header per
// frame so we can drop frames without desyncing. Layout:
//
//   bytes 0-1 : predictor (int16, little-endian) at the start of this frame
//   byte  2   : step index (uint8, 0..88)
//   byte  3   : reserved (0)
//   bytes 4..N: 4-bit samples, two per byte (low nibble first)
//
// A 20 ms frame at 8 kHz = 160 samples = 80 sample-bytes + 4 header = 84 B.
// A 20 ms frame at 4 kHz =  80 samples = 40 sample-bytes + 4 header = 44 B.

class AdpcmCodec extends VoiceCodecImpl {
  @override
  final int sampleRate;
  AdpcmCodec({required this.sampleRate});

  static const _stepTable = <int>[
    7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45,
    50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230,
    253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963,
    1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024,
    3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493,
    10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623,
    27086, 29794, 32767,
  ];
  static const _indexTable = <int>[
    -1, -1, -1, -1, 2, 4, 6, 8,
    -1, -1, -1, -1, 2, 4, 6, 8,
  ];

  int _encPredictor = 0;
  int _encStepIndex = 0;
  int _decPredictor = 0;
  int _decStepIndex = 0;

  @override
  VoiceCodec get codec =>
      sampleRate == 4000 ? VoiceCodec.adpcm4 : VoiceCodec.adpcm8;

  @override
  int get frameSamples => sampleRate ~/ 50; // 20 ms

  @override
  void reset() {
    _encPredictor = 0;
    _encStepIndex = 0;
    _decPredictor = 0;
    _decStepIndex = 0;
  }

  @override
  Uint8List encode(Int16List pcm) {
    final n = pcm.length;
    final out = Uint8List(4 + (n + 1) ~/ 2);
    // Header: predictor + step index at frame start.
    out[0] = _encPredictor & 0xFF;
    out[1] = (_encPredictor >> 8) & 0xFF;
    out[2] = _encStepIndex & 0xFF;
    out[3] = 0;

    int byteIndex = 4;
    int nibbleHigh = 0;
    bool highNext = false;

    for (var i = 0; i < n; i++) {
      final code = _encodeSample(pcm[i]);
      if (highNext) {
        out[byteIndex++] = (code << 4) | nibbleHigh;
        highNext = false;
      } else {
        nibbleHigh = code;
        highNext = true;
      }
    }
    if (highNext) out[byteIndex] = nibbleHigh;
    return out;
  }

  @override
  Int16List decode(Uint8List frame) {
    if (frame.length < 4) return Int16List(0);
    _decPredictor = (frame[1] << 8) | frame[0];
    if (_decPredictor & 0x8000 != 0) _decPredictor -= 0x10000;
    _decStepIndex = frame[2];
    if (_decStepIndex < 0) _decStepIndex = 0;
    if (_decStepIndex > 88) _decStepIndex = 88;

    final sampleBytes = frame.length - 4;
    final out = Int16List(sampleBytes * 2);
    int outIdx = 0;
    for (var i = 0; i < sampleBytes; i++) {
      final b = frame[4 + i];
      out[outIdx++] = _decodeSample(b & 0x0F);
      out[outIdx++] = _decodeSample((b >> 4) & 0x0F);
    }
    return out;
  }

  int _encodeSample(int sample) {
    var step = _stepTable[_encStepIndex];
    var diff = sample - _encPredictor;
    var sign = 0;
    if (diff < 0) {
      sign = 8;
      diff = -diff;
    }

    var code = 0;
    var diffq = step >> 3;
    if (diff >= step)        { code |= 4; diff -= step; diffq += step; }
    if (diff >= (step >> 1)) { code |= 2; diff -= step >> 1; diffq += step >> 1; }
    if (diff >= (step >> 2)) { code |= 1; diffq += step >> 2; }

    if (sign != 0) {
      _encPredictor -= diffq;
    } else {
      _encPredictor += diffq;
    }
    if (_encPredictor > 32767) _encPredictor = 32767;
    if (_encPredictor < -32768) _encPredictor = -32768;

    _encStepIndex += _indexTable[code];
    if (_encStepIndex < 0) _encStepIndex = 0;
    if (_encStepIndex > 88) _encStepIndex = 88;

    return code | sign;
  }

  int _decodeSample(int code) {
    final step = _stepTable[_decStepIndex];
    var diffq = step >> 3;
    if (code & 4 != 0) diffq += step;
    if (code & 2 != 0) diffq += step >> 1;
    if (code & 1 != 0) diffq += step >> 2;

    if (code & 8 != 0) {
      _decPredictor -= diffq;
    } else {
      _decPredictor += diffq;
    }
    if (_decPredictor > 32767) _decPredictor = 32767;
    if (_decPredictor < -32768) _decPredictor = -32768;

    _decStepIndex += _indexTable[code];
    if (_decStepIndex < 0) _decStepIndex = 0;
    if (_decStepIndex > 88) _decStepIndex = 88;

    return _decPredictor;
  }
}

// ─── Helpers ────────────────────────────────────────────────────────────────

/// Downsample 8 kHz PCM16 to 4 kHz by averaging pairs of samples.
/// Cheap low-pass; good enough for speech.
Int16List downsample8kTo4k(Int16List src) {
  final out = Int16List(src.length ~/ 2);
  for (var i = 0; i < out.length; i++) {
    final a = src[i * 2];
    final b = src[i * 2 + 1];
    out[i] = ((a + b) >> 1).clamp(-32768, 32767);
  }
  return out;
}

/// Upsample 4 kHz PCM16 to 8 kHz by linear interpolation.
Int16List upsample4kTo8k(Int16List src) {
  if (src.isEmpty) return Int16List(0);
  final out = Int16List(src.length * 2);
  for (var i = 0; i < src.length; i++) {
    final a = src[i];
    final b = i + 1 < src.length ? src[i + 1] : a;
    out[i * 2]     = a;
    out[i * 2 + 1] = ((a + b) >> 1).clamp(-32768, 32767);
  }
  return out;
}

/// RMS level of a PCM16 buffer, normalized to 0..1 for VU meters.
double pcm16Rms(Int16List samples) {
  if (samples.isEmpty) return 0;
  double sumSq = 0;
  for (var i = 0; i < samples.length; i++) {
    final s = samples[i] / 32768.0;
    sumSq += s * s;
  }
  return math.sqrt(sumSq / samples.length).clamp(0.0, 1.0);
}
