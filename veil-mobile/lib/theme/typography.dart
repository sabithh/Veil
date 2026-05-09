// Veil Typography
// Space Grotesk for headings, Inter for body

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

abstract class VeilTypography {
  // ─── Display / Headings (Space Grotesk) ─────────────
  static TextStyle get displayLarge => GoogleFonts.spaceGrotesk(
    fontSize: 48,
    fontWeight: FontWeight.w700,
    color: VeilColors.textPrimary,
    letterSpacing: -1.5,
    height: 1.1,
  );

  static TextStyle get displayMedium => GoogleFonts.spaceGrotesk(
    fontSize: 36,
    fontWeight: FontWeight.w700,
    color: VeilColors.textPrimary,
    letterSpacing: -1.0,
    height: 1.15,
  );

  static TextStyle get headlineLarge => GoogleFonts.spaceGrotesk(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: VeilColors.textPrimary,
    letterSpacing: -0.5,
    height: 1.2,
  );

  static TextStyle get headlineMedium => GoogleFonts.spaceGrotesk(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: VeilColors.textPrimary,
    letterSpacing: -0.3,
    height: 1.25,
  );

  static TextStyle get headlineSmall => GoogleFonts.spaceGrotesk(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: VeilColors.textPrimary,
    height: 1.3,
  );

  static TextStyle get titleLarge => GoogleFonts.spaceGrotesk(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    color: VeilColors.textPrimary,
    height: 1.3,
  );

  static TextStyle get titleMedium => GoogleFonts.spaceGrotesk(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    color: VeilColors.textPrimary,
    letterSpacing: 0.1,
    height: 1.35,
  );

  // ─── Body / UI (Inter) ───────────────────────────────
  static TextStyle get bodyLarge => GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: VeilColors.textPrimary,
    height: 1.5,
  );

  static TextStyle get bodyMedium => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: VeilColors.textSecondary,
    height: 1.5,
  );

  static TextStyle get bodySmall => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: VeilColors.textMuted,
    height: 1.4,
  );

  static TextStyle get labelLarge => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: VeilColors.textPrimary,
    letterSpacing: 0.5,
    height: 1.3,
  );

  static TextStyle get labelMedium => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: VeilColors.textSecondary,
    letterSpacing: 0.4,
    height: 1.3,
  );

  static TextStyle get labelSmall => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: VeilColors.textMuted,
    letterSpacing: 0.5,
    height: 1.3,
  );

  // ─── Monospace (for keys, frequencies) ──────────────
  static TextStyle get mono => GoogleFonts.sourceCodePro(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: VeilColors.textSecondary,
    height: 1.5,
    letterSpacing: 0.3,
  );

  static TextStyle get monoLarge => GoogleFonts.sourceCodePro(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: VeilColors.purple,
    height: 1.4,
    letterSpacing: 0.5,
  );

  // ─── Special / Wordmark ──────────────────────────────
  static TextStyle get wordmark => GoogleFonts.spaceGrotesk(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    color: VeilColors.textPrimary,
    letterSpacing: -1.0,
  );

  static TextStyle get tagline => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: VeilColors.textMuted,
    letterSpacing: 0.5,
    fontStyle: FontStyle.italic,
  );

  // ─── TextTheme for MaterialApp ───────────────────────
  static TextTheme get textTheme => TextTheme(
    displayLarge:   displayLarge,
    displayMedium:  displayMedium,
    displaySmall:   GoogleFonts.spaceGrotesk(
      fontSize: 30, fontWeight: FontWeight.w700, color: VeilColors.textPrimary,
    ),
    headlineLarge:  headlineLarge,
    headlineMedium: headlineMedium,
    headlineSmall:  headlineSmall,
    titleLarge:     titleLarge,
    titleMedium:    titleMedium,
    titleSmall:     GoogleFonts.spaceGrotesk(
      fontSize: 14, fontWeight: FontWeight.w500, color: VeilColors.textPrimary,
    ),
    bodyLarge:      bodyLarge,
    bodyMedium:     bodyMedium,
    bodySmall:      bodySmall,
    labelLarge:     labelLarge,
    labelMedium:    labelMedium,
    labelSmall:     labelSmall,
  );
}
