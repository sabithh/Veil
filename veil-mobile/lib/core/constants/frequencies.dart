// Veil Frequency Registry
// Predefined frequency list for offline radio communication

class VeilFrequencies {
  // ─── ISM Band Fallbacks (globally licence-free) ──────────────────────────────
  static const double ism433  = 433.0;   // MHz — 433 MHz ISM band
  static const double ism868  = 868.0;   // MHz — 868 MHz ISM (EU)
  static const double ism915  = 915.0;   // MHz — 915 MHz ISM (Americas)

  // ─── TV White Space Candidates ───────────────────────────────────────────────
  // UHF TV channels (unused = "white space")
  // Channel 14–36 (470–608 MHz) and 38–51 (614–698 MHz) in many regions
  static const List<double> tvWhitespace = [
    470.0, 476.0, 482.0, 488.0, 494.0,
    500.0, 506.0, 512.0, 518.0, 524.0,
    530.0, 536.0, 542.0, 548.0, 554.0,
    560.0, 566.0, 572.0, 578.0, 584.0,
    590.0, 596.0, 608.0, 614.0, 620.0,
    626.0, 632.0, 638.0, 644.0, 650.0,
    656.0, 662.0, 668.0, 674.0,
  ];

  // ─── Default Frequency Set (when spectrum DB unavailable) ────────────────────
  static const List<double> defaultFrequencies = [
    476.0,  // Primary (TV whitespace Ch14)
    488.0,  // Backup 1
    500.0,  // Backup 2
    512.0,  // Backup 3
    524.0,  // Backup 4
    433.0,  // Backup 5 — ISM fallback
    868.0,  // Backup 6 — ISM fallback
    915.0,  // Backup 7 — ISM fallback
  ];

  /// All known frequencies (TV whitespace + ISM bands)
  static List<double> get allFrequencies => [
    ...tvWhitespace,
    ism433,
    ism868,
    ism915,
  ];

  /// Select primary and backup frequencies from a candidate list
  static ({double primary, List<double> backups}) selectFrequencies(
    List<double> availableFrequencies,
  ) {
    final sorted = List<double>.from(availableFrequencies)..sort();
    if (sorted.isEmpty) {
      return (primary: defaultFrequencies.first, backups: defaultFrequencies.skip(1).toList());
    }
    final primary = sorted.first;
    final backups = sorted.skip(1).take(7).toList();
    // Always append ISM fallbacks if not already present
    for (final freq in [ism433, ism868, ism915]) {
      if (!backups.contains(freq) && freq != primary) {
        backups.add(freq);
      }
    }
    return (primary: primary, backups: backups);
  }

  /// Human-readable frequency label
  static String formatMHz(double freqMHz) {
    return '${freqMHz.toStringAsFixed(1)} MHz';
  }

  /// Get approximate channel name
  static String channelName(double freqMHz) {
    if (freqMHz >= 470 && freqMHz <= 698) {
      final ch = ((freqMHz - 470) / 6).floor() + 14;
      return 'TV Ch$ch';
    }
    if (freqMHz == 433.0) return 'ISM 433';
    if (freqMHz == 868.0) return 'ISM 868';
    if (freqMHz == 915.0) return 'ISM 915';
    return formatMHz(freqMHz);
  }
}
