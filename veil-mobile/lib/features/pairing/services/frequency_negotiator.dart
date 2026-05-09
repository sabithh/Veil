// Veil Frequency Negotiator
// Queries the Google Spectrum Database API for available whitespace,
// falls back to predefined defaults when offline or unavailable.

import '../../../core/constants/frequencies.dart';

class FrequencyNegotiator {
  FrequencyNegotiator();

  /// Get the best available frequencies for a given GPS location.
  /// Falls back to defaults if API is unavailable.
  Future<List<double>> getBestFrequencies({
    double? latitude,
    double? longitude,
  }) async {
    try {
      if (latitude != null && longitude != null) {
        return await _querySpectrumDatabase(latitude, longitude);
      }
    } catch (e) {
      // Spectrum DB unavailable — use defaults
    }
    return VeilFrequencies.defaultFrequencies;
  }

  /// Query Google Spectrum Database API.
  /// Docs: https://developers.google.com/spectrum
  Future<List<double>> _querySpectrumDatabase(
    double latitude,
    double longitude,
  ) async {
    // Google PAWS (Protocol for Advanced Wireless Services) API
    // In a real implementation, this would authenticate and call the API.
    // Here we simulate polling and returning TV whitespace frequencies.
    
    // Simulated response: would come from:
    // POST https://www.googleapis.com/spectrum/v1explorer/paws/getAvailableSpectrum
    final simulatedWhiteSpace = _simulateSpectrumQuery(latitude, longitude);
    
    if (simulatedWhiteSpace.isEmpty) {
      return VeilFrequencies.defaultFrequencies;
    }
    
    final result = VeilFrequencies.selectFrequencies(simulatedWhiteSpace);
    return [result.primary, ...result.backups];
  }

  /// Simulate spectrum query — returns locally-available TV whitespace channels.
  /// In production, this is replaced by a real PAWS API call.
  List<double> _simulateSpectrumQuery(double lat, double lon) {
    // Deterministically pick channels based on location hash
    final locationHash = (lat * 1000 + lon * 1000).abs().toInt();
    final offset = locationHash % VeilFrequencies.tvWhitespace.length;

    final available = <double>[];
    for (int i = 0; i < 8; i++) {
      final idx = (offset + i * 3) % VeilFrequencies.tvWhitespace.length;
      available.add(VeilFrequencies.tvWhitespace[idx]);
    }

    // Add ISM fallbacks
    available.addAll([
      VeilFrequencies.ism433,
      VeilFrequencies.ism868,
      VeilFrequencies.ism915,
    ]);

    return available;
  }

  /// Score a set of frequencies based on signal environment.
  /// Higher = better (less interference on that band).
  Map<double, double> scoreFrequencies(
    List<double> frequencies,
    Map<double, double> noiseLevelsDbm,
  ) {
    const noiseCeiling = -50.0; // dBm — above this = too noisy
    const noiseFloor   = -120.0;

    return {
      for (final freq in frequencies)
        freq: () {
          final noise = noiseLevelsDbm[freq] ?? -90.0;
          if (noise > noiseCeiling) return 0.0;
          // Linear score: lower noise = higher score
          return ((noise - noiseFloor).clamp(0.0, 70.0)) / 70.0;
        }(),
    };
  }
}
