// RetroTheme — Warm analog/film palette for the HERE section
// Used exclusively within lib/features/here/ — rest of Veil keeps VeilColors.

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract class RetroColors {
  // ─── Paper & Surfaces ──────────────────────────────────────────────
  static const Color paper         = Color(0xFFF5F0E8);  // Warm cream page
  static const Color paperDark     = Color(0xFFEDE8DC);  // Slightly darker paper
  static const Color paperDeep     = Color(0xFFE4DDD0);  // Deepest cream surface
  static const Color paperBorder   = Color(0xFFC4BAA8);  // Aged border / divider
  static const Color paperShadow   = Color(0xFFB8AF9E);  // Deeper shadow line

  // ─── Ink & Text ───────────────────────────────────────────────────
  static const Color ink           = Color(0xFF2C1810);  // Dark brown ink (primary text)
  static const Color inkFaint      = Color(0xFF8B7355);  // Faded ink (secondary)
  static const Color inkMuted      = Color(0xFFAFA090);  // Very faint (muted)
  static const Color inkWhite      = Color(0xFFF8F5EE);  // Off-white (text on dark)

  // ─── Film / Accent Colors ─────────────────────────────────────────
  static const Color filmRed       = Color(0xFFC8402A);  // Warm analog red (accents)
  static const Color filmRedFaint  = Color(0x22C8402A);
  static const Color filmYellow    = Color(0xFFD4A017);  // Kodak yellow
  static const Color filmTeal      = Color(0xFF2D6A6A);  // Vintage teal
  static const Color filmBrown     = Color(0xFF7A5C3E);  // Warm brown

  // ─── Polaroid ─────────────────────────────────────────────────────
  static const Color polaroidWhite = Color(0xFFF8F5EE);  // Print surface
  static const Color polaroidShadow = Color(0x66000000); // Realistic shadow

  // ─── Gradients ────────────────────────────────────────────────────
  static const LinearGradient paperGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF8F3EB), Color(0xFFEDE6D6)],
  );

  static const LinearGradient vignetteGradient = LinearGradient(
    begin: Alignment.center,
    end: Alignment.topLeft,
    colors: [Colors.transparent, Color(0x33000000)],
  );

  // ─── Sepia Color Filter ───────────────────────────────────────────
  /// Apply to ColorFiltered to give photos a warm analog look.
  static const ColorFilter sepiaMatrix = ColorFilter.matrix(<double>[
    0.393, 0.769, 0.189, 0, 0,
    0.349, 0.686, 0.168, 0, 0,
    0.272, 0.534, 0.131, 0, 0,
    0,     0,     0,     1, 0,
  ]);

  /// Lighter sepia for subtle warming
  static const ColorFilter warmMatrix = ColorFilter.matrix(<double>[
    1.1,   0.05,  0,     0, 8,
    0,     1.0,   0,     0, 4,
    0,     0,     0.9,   0, 0,
    0,     0,     0,     1, 0,
  ]);
}

abstract class RetroType {
  // Courier for that typewriter / film-canister feel
  static TextStyle get stampTitle => GoogleFonts.courierPrime(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: RetroColors.ink,
    letterSpacing: 4,
  );

  static TextStyle get stampLabel => GoogleFonts.courierPrime(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: RetroColors.ink,
    letterSpacing: 2,
  );

  static TextStyle get username => GoogleFonts.courierPrime(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    color: RetroColors.ink,
    letterSpacing: 0.5,
  );

  static TextStyle get caption => GoogleFonts.courierPrime(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: RetroColors.inkFaint,
    height: 1.5,
  );

  static TextStyle get timestamp => GoogleFonts.courierPrime(
    fontSize: 10,
    color: RetroColors.inkMuted,
    letterSpacing: 0.3,
  );

  static TextStyle get counter => GoogleFonts.courierPrime(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    color: RetroColors.inkWhite,
    letterSpacing: 1.5,
  );

  static TextStyle get filterLabel => GoogleFonts.courierPrime(
    fontSize: 9,
    fontWeight: FontWeight.w600,
    color: RetroColors.inkFaint,
    letterSpacing: 1,
  );
}
