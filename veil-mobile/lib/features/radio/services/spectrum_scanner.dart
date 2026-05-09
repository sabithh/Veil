// Veil Spectrum Scanner
// Scans candidate frequencies and builds a quality map for AI input.

import 'dart:async';
import 'radio_manager.dart';

class SpectrumScanner {
  final VeilRadioInterface _radio;

  SpectrumScanner({required VeilRadioInterface radio}) : _radio = radio;

  /// Scan all candidate frequencies and return quality scores.
  /// Lower noise = higher score (0.0–1.0).
  Future<Map<double, double>> scan(List<double> frequencies) async {
    return _radio.scanAvailableFrequencies(frequencies);
  }

  /// Find the best frequency from a scan result.
  double? bestFrequency(Map<double, double> scores) {
    if (scores.isEmpty) return null;
    double? best;
    double bestScore = -1;
    for (final entry in scores.entries) {
      if (entry.value > bestScore) {
        bestScore = entry.value;
        best = entry.key;
      }
    }
    return best;
  }

  /// Watch signal quality on the active frequency.
  Stream<double> watchActiveQuality({
    required double frequency,
    Duration interval = const Duration(seconds: 10),
  }) async* {
    while (true) {
      yield await _radio.measureSignalQuality(frequency);
      await Future.delayed(interval);
    }
  }
}
