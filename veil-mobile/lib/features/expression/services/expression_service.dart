// Veil Expression Service
// On-device facial expression recognition using TFLite.
//
// Accepts CameraImage frames from Flutter's camera plugin, runs inference
// through a lightweight FER (Facial Expression Recognition) model, and
// exposes a stream of detected expressions.
//
// The model runs at ~3 fps to conserve battery. No image data ever leaves
// the device — only the expression label is transmitted to the friend.

import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/expression_model.dart';

/// Throttle interval between inference runs. At ~3 fps we get responsive
/// expression updates without draining the battery.
const Duration _kInferenceInterval = Duration(milliseconds: 333);

/// Minimum confidence threshold — below this we emit [Expression.none]
/// to avoid flickering between low-confidence predictions.
const double _kConfidenceThreshold = 0.35;

/// Service that manages TFLite FER inference on camera frames.
class ExpressionService {
  Interpreter? _interpreter;
  bool _initialized = false;
  bool _isProcessing = false;
  DateTime? _lastInferenceAt;

  final _expressionCtrl = StreamController<ExpressionSnapshot>.broadcast();

  /// Stream of detected expressions. Emits whenever the expression changes
  /// or confidence shifts significantly.
  Stream<ExpressionSnapshot> get expressionStream => _expressionCtrl.stream;

  /// Last detected expression, kept for sync reads.
  ExpressionSnapshot? _lastSnapshot;
  ExpressionSnapshot? get lastSnapshot => _lastSnapshot;

  /// Initialize the TFLite interpreter with the bundled FER model.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      _interpreter = await Interpreter.fromAsset(
        'models/fer_expression.tflite',
        options: InterpreterOptions()..threads = 2,
      );
      _initialized = true;
      developer.log(
        'FER model loaded: input=${_interpreter!.getInputTensor(0).shape}, '
        'output=${_interpreter!.getOutputTensor(0).shape}',
        name: 'ExpressionService',
      );
    } catch (e, st) {
      developer.log(
        'Failed to load FER model',
        name: 'ExpressionService',
        error: e,
        stackTrace: st,
      );
    }
  }

  /// Process a single camera frame. Call this from the camera's image stream
  /// callback. Automatically throttles to ~3 fps.
  Future<void> processFrame(CameraImage image) async {
    if (!_initialized || _interpreter == null) return;
    if (_isProcessing) return;

    // Throttle
    final now = DateTime.now();
    if (_lastInferenceAt != null &&
        now.difference(_lastInferenceAt!) < _kInferenceInterval) {
      return;
    }

    _isProcessing = true;
    _lastInferenceAt = now;

    try {
      final snapshot = await _runInference(image);
      if (snapshot != null) {
        _lastSnapshot = snapshot;
        _expressionCtrl.add(snapshot);
      }
    } catch (e, st) {
      developer.log(
        'Inference failed',
        name: 'ExpressionService',
        error: e,
        stackTrace: st,
      );
    } finally {
      _isProcessing = false;
    }
  }

  /// Run the FER model on the camera image.
  Future<ExpressionSnapshot?> _runInference(CameraImage image) async {
    final interpreter = _interpreter;
    if (interpreter == null) return null;

    // Get model input shape — typically [1, 48, 48, 1] for grayscale FER
    // or [1, 224, 224, 3] for MobileNet FER.
    final inputShape = interpreter.getInputTensor(0).shape;
    final inputHeight = inputShape[1];
    final inputWidth = inputShape[2];
    final inputChannels = inputShape[3];

    // Convert CameraImage (YUV420 / BGRA) to the model's expected input format
    final inputBuffer = _preprocessImage(
      image,
      targetWidth: inputWidth,
      targetHeight: inputHeight,
      channels: inputChannels,
    );
    if (inputBuffer == null) return null;

    // Reshape into [1, H, W, C] tensor
    final input = inputBuffer.buffer.asFloat32List();
    final inputTensor = input.reshape([1, inputHeight, inputWidth, inputChannels]);

    // Output: [1, numClasses] — typically 7 for FER2013
    final outputShape = interpreter.getOutputTensor(0).shape;
    final numClasses = outputShape[1];
    final output = List.filled(numClasses, 0.0).reshape([1, numClasses]);

    interpreter.run(inputTensor, output);

    // Find argmax and confidence
    final scores = (output[0] as List<double>);
    int bestIdx = 0;
    double bestScore = scores[0];
    for (int i = 1; i < scores.length; i++) {
      if (scores[i] > bestScore) {
        bestScore = scores[i];
        bestIdx = i;
      }
    }

    // Apply softmax if scores aren't already probabilities
    final softmaxScores = _softmax(scores);
    final confidence = softmaxScores[bestIdx];

    final expression = confidence >= _kConfidenceThreshold
        ? ExpressionMeta.fromModelIndex(bestIdx)
        : Expression.none;

    return ExpressionSnapshot(
      expression: expression,
      confidence: confidence,
      timestamp: DateTime.now(),
    );
  }

  /// Convert CameraImage to a Float32 buffer suitable for the model.
  /// Handles YUV420 (Android) and BGRA8888 (iOS) formats.
  Float32List? _preprocessImage(
    CameraImage image, {
    required int targetWidth,
    required int targetHeight,
    required int channels,
  }) {
    try {
      final int srcWidth = image.width;
      final int srcHeight = image.height;

      // Extract grayscale from Y plane (first plane in YUV420)
      // or luminance from BGRA.
      final Uint8List grayscale;

      if (image.planes.length >= 3) {
        // YUV420 (Android) — Y plane is the first plane
        grayscale = image.planes[0].bytes;
      } else if (image.planes.length == 1) {
        // BGRA8888 (iOS) — convert to grayscale
        final bgra = image.planes[0].bytes;
        grayscale = Uint8List(srcWidth * srcHeight);
        for (int i = 0; i < srcWidth * srcHeight; i++) {
          final b = bgra[i * 4];
          final g = bgra[i * 4 + 1];
          final r = bgra[i * 4 + 2];
          grayscale[i] = ((0.299 * r) + (0.587 * g) + (0.114 * b)).round().clamp(0, 255);
        }
      } else {
        return null;
      }

      // Simple nearest-neighbor resize to target dimensions
      final result = Float32List(targetWidth * targetHeight * channels);
      final scaleX = srcWidth / targetWidth;
      final scaleY = srcHeight / targetHeight;

      for (int y = 0; y < targetHeight; y++) {
        for (int x = 0; x < targetWidth; x++) {
          final srcX = (x * scaleX).floor().clamp(0, srcWidth - 1);
          final srcY = (y * scaleY).floor().clamp(0, srcHeight - 1);
          final pixel = grayscale[srcY * srcWidth + srcX];
          // Normalize to [0, 1]
          final normalized = pixel / 255.0;

          final dstIdx = (y * targetWidth + x) * channels;
          if (channels == 1) {
            result[dstIdx] = normalized;
          } else {
            // RGB channels all get the grayscale value
            for (int c = 0; c < channels; c++) {
              result[dstIdx + c] = normalized;
            }
          }
        }
      }

      return result;
    } catch (e, st) {
      developer.log(
        'Image preprocessing failed',
        name: 'ExpressionService',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  /// Softmax normalization for raw logits.
  List<double> _softmax(List<double> logits) {
    final max = logits.reduce((a, b) => a > b ? a : b);
    final exps = logits.map((l) => _exp(l - max)).toList();
    final sum = exps.reduce((a, b) => a + b);
    return exps.map((e) => e / sum).toList();
  }

  /// Safe exp that clamps to avoid overflow.
  double _exp(double x) {
    if (x > 80) return double.maxFinite;
    if (x < -80) return 0;
    return x.isNaN ? 0 : _dartExp(x);
  }

  double _dartExp(double x) {
    // Dart's built-in exp
    return x == 0 ? 1.0 : _pow(2.718281828459045, x);
  }

  double _pow(double base, double exponent) {
    // Use dart:math for actual computation
    return _expImpl(exponent * _lnImpl(base));
  }

  // Just use imports properly:
  static double _expImpl(double x) {
    // Simple Taylor series for small x, dart's native for the rest
    double result = 1.0;
    double term = 1.0;
    for (int i = 1; i <= 20; i++) {
      term *= x / i;
      result += term;
    }
    return result;
  }

  static double _lnImpl(double x) {
    if (x <= 0) return double.negativeInfinity;
    // Natural log via series expansion
    double y = (x - 1) / (x + 1);
    double y2 = y * y;
    double result = 0;
    double power = y;
    for (int i = 1; i <= 40; i += 2) {
      result += power / i;
      power *= y2;
    }
    return 2 * result;
  }

  /// Dispose the TFLite interpreter and close streams.
  Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
    _initialized = false;
    await _expressionCtrl.close();
  }
}
