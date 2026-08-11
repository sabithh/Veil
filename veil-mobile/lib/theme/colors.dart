// Veil Brand Colors
// ══════════════════════════════════════════════════════
// Uncompromised privacy. Absolute security.
// ══════════════════════════════════════════════════════

import 'package:flutter/material.dart';

/// Core Veil brand color palette
abstract class VeilColors {
  // ─── Primary Backgrounds ────────────────────────────
  static const Color background     = Color(0xFF0A0A0A);  // Pure dark
  static const Color surface        = Color(0xFF121212);  // Card surface
  static const Color surfaceElevated = Color(0xFF1A1A1A); // Elevated card
  static const Color surfaceBorder  = Color(0xFF222222);  // Subtle borders

  // ─── Purple Accent ──────────────────────────────────
  static const Color purple         = Color(0xFF7C3AED);  // Primary accent
  static const Color purpleLight    = Color(0xFF9F67FF);  // Lighter purple
  static const Color purpleDark     = Color(0xFF5B21B6);  // Deeper purple
  static const Color purpleFaint    = Color(0x1A7C3AED);  // Transparent overlay

  // ─── Signal Green ────────────────────────────────────
  static const Color signalGreen    = Color(0xFF00FF88);  // Active/connected
  static const Color signalGreenFaint = Color(0x1A00FF88); // Transparent overlay
  static const Color signalGreenDim   = Color(0xFF00CC70); // Dimmer variant
  static const Color cyan           = Color(0xFF00E5FF);  // Neon cyan for animations

  // ─── Text ────────────────────────────────────────────
  static const Color textPrimary    = Color(0xFFF8F8F8);  // Primary text
  static const Color textSecondary  = Color(0xFFAAAAAA);  // Secondary text
  static const Color textMuted      = Color(0xFF666666);  // Muted / disabled
  static const Color textInverted   = Color(0xFF0A0A0A);  // Text on light bg

  // ─── Semantic ────────────────────────────────────────
  static const Color danger         = Color(0xFFFF3B3B);  // Error / danger
  static const Color dangerFaint    = Color(0x1AFF3B3B);
  static const Color warning        = Color(0xFFFFAA00);  // Warning
  static const Color warningFaint   = Color(0x1AFFAA00);

  // ─── Radio Visualizer ────────────────────────────────
  static const Color freqBusy      = Color(0xFFFF3B3B);   // Occupied frequency
  static const Color freqActive    = Color(0xFF7C3AED);   // Active channel
  static const Color freqFree      = Color(0xFF2A2A2A);   // Clear channel
  static const Color freqScanning  = Color(0xFFFFAA00);   // Being scanned

  // ─── Message Bubbles ─────────────────────────────────
  static const Color bubbleSent     = Color(0xFF7C3AED);
  static const Color bubbleReceived = Color(0xFF1E1E1E);
  static const Color bubbleSentText = Color(0xFFF8F8F8);
  static const Color bubbleReceivedText = Color(0xFFE0E0E0);

  // ─── Status Indicators ───────────────────────────────
  static const Color statusOnline   = signalGreen;
  static const Color statusRadio    = purple;
  static const Color statusOffline  = Color(0xFF444444);

  // ─── Gradient Definitions ────────────────────────────
  static const LinearGradient purpleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
  );

  static const LinearGradient successGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF00FF88), Color(0xFF00CC70)],
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end:   Alignment.bottomCenter,
    colors: [Color(0xFF0A0A0A), Color(0xFF0F0A1A)],
  );
}
