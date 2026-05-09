// Veil Theme
// Full Material3 dark theme with purple accents

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'colors.dart';
import 'typography.dart';

abstract class VeilTheme {
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: VeilColors.background,
      colorScheme: _colorScheme,
      textTheme: VeilTypography.textTheme,
      appBarTheme: _appBarTheme,
      cardTheme: _cardTheme,
      inputDecorationTheme: _inputDecorationTheme,
      elevatedButtonTheme: _elevatedButtonTheme,
      textButtonTheme: _textButtonTheme,
      outlinedButtonTheme: _outlinedButtonTheme,
      floatingActionButtonTheme: _fabTheme,
      bottomNavigationBarTheme: _bottomNavTheme,
      dividerTheme: _dividerTheme,
      checkboxTheme: _checkboxTheme,
      switchTheme: _switchTheme,
      listTileTheme: _listTileTheme,
      dialogTheme: _dialogTheme,
      snackBarTheme: _snackBarTheme,
    );
  }

  // ─── Color Scheme ────────────────────────────────────
  static const ColorScheme _colorScheme = ColorScheme(
    brightness:        Brightness.dark,
    primary:           VeilColors.purple,
    onPrimary:         VeilColors.textPrimary,
    primaryContainer:  VeilColors.purpleDark,
    onPrimaryContainer: VeilColors.textPrimary,
    secondary:         VeilColors.signalGreen,
    onSecondary:       VeilColors.textInverted,
    secondaryContainer: Color(0xFF003322),
    onSecondaryContainer: VeilColors.signalGreen,
    error:             VeilColors.danger,
    onError:           VeilColors.textPrimary,
    errorContainer:    VeilColors.dangerFaint,
    onErrorContainer:  VeilColors.danger,
    surface:           VeilColors.surface,
    onSurface:         VeilColors.textPrimary,
    surfaceContainerHighest: VeilColors.surfaceElevated,
    onSurfaceVariant:  VeilColors.textSecondary,
    outline:           VeilColors.surfaceBorder,
    outlineVariant:    Color(0xFF1E1E1E),
    shadow:            Colors.black,
    scrim:             Colors.black87,
    inverseSurface:    VeilColors.textPrimary,
    onInverseSurface:  VeilColors.background,
    inversePrimary:    VeilColors.purpleDark,
  );

  // ─── AppBar ──────────────────────────────────────────
  static const AppBarTheme _appBarTheme = AppBarTheme(
    backgroundColor:     VeilColors.background,
    foregroundColor:     VeilColors.textPrimary,
    elevation:           0,
    scrolledUnderElevation: 0,
    centerTitle:         false,
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor:           Colors.transparent,
      statusBarIconBrightness:  Brightness.light,
      statusBarBrightness:      Brightness.dark,
    ),
  );

  // ─── Card ────────────────────────────────────────────
  static final CardThemeData _cardTheme = CardThemeData(
    color:        VeilColors.surface,
    elevation:    0,
    shape:        RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: VeilColors.surfaceBorder, width: 1),
    ),
    margin:       EdgeInsets.zero,
  );

  // ─── Input Decoration ────────────────────────────────
  static final InputDecorationTheme _inputDecorationTheme = InputDecorationTheme(
    filled:       true,
    fillColor:    VeilColors.surfaceElevated,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: VeilColors.surfaceBorder, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: VeilColors.surfaceBorder, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: VeilColors.purple, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: VeilColors.danger, width: 1),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: VeilColors.danger, width: 1.5),
    ),
    hintStyle:    const TextStyle(color: VeilColors.textMuted, fontSize: 14),
    labelStyle:   const TextStyle(color: VeilColors.textSecondary, fontSize: 14),
    errorStyle:   const TextStyle(color: VeilColors.danger, fontSize: 12),
    prefixIconColor: VeilColors.textMuted,
    suffixIconColor: VeilColors.textMuted,
  );

  // ─── Elevated Button ─────────────────────────────────
  static final ElevatedButtonThemeData _elevatedButtonTheme = ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor:   VeilColors.purple,
      foregroundColor:   VeilColors.textPrimary,
      disabledBackgroundColor: VeilColors.surfaceBorder,
      disabledForegroundColor: VeilColors.textMuted,
      elevation:         0,
      padding:           const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      minimumSize:       const Size(double.infinity, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
    ),
  );

  // ─── Text Button ─────────────────────────────────────
  static final TextButtonThemeData _textButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: VeilColors.purple,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
    ),
  );

  // ─── Outlined Button ─────────────────────────────────
  static final OutlinedButtonThemeData _outlinedButtonTheme = OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: VeilColors.purple,
      side: const BorderSide(color: VeilColors.purple, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      minimumSize: const Size(double.infinity, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  // ─── FAB ─────────────────────────────────────────────
  static const FloatingActionButtonThemeData _fabTheme = FloatingActionButtonThemeData(
    backgroundColor: VeilColors.purple,
    foregroundColor: VeilColors.textPrimary,
    elevation: 4,
    shape: CircleBorder(),
  );

  // ─── Bottom Nav ──────────────────────────────────────
  static const BottomNavigationBarThemeData _bottomNavTheme = BottomNavigationBarThemeData(
    backgroundColor:         VeilColors.surface,
    selectedItemColor:       VeilColors.purple,
    unselectedItemColor:     VeilColors.textMuted,
    type:                    BottomNavigationBarType.fixed,
    elevation:               0,
    showUnselectedLabels:    true,
  );

  // ─── Divider ─────────────────────────────────────────
  static const DividerThemeData _dividerTheme = DividerThemeData(
    color:     VeilColors.surfaceBorder,
    thickness: 1,
    space:     1,
  );

  // ─── Checkbox ────────────────────────────────────────
  static final CheckboxThemeData _checkboxTheme = CheckboxThemeData(
    fillColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return VeilColors.purple;
      return Colors.transparent;
    }),
    checkColor: WidgetStateProperty.all(VeilColors.textPrimary),
    side: const BorderSide(color: VeilColors.textMuted, width: 1.5),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  );

  // ─── Switch ──────────────────────────────────────────
  static final SwitchThemeData _switchTheme = SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return VeilColors.textPrimary;
      return VeilColors.textMuted;
    }),
    trackColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.selected)) return VeilColors.purple;
      return VeilColors.surfaceElevated;
    }),
  );

  // ─── List Tile ───────────────────────────────────────
  static const ListTileThemeData _listTileTheme = ListTileThemeData(
    contentPadding:   EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    tileColor:        Colors.transparent,
    textColor:        VeilColors.textPrimary,
    iconColor:        VeilColors.textSecondary,
    minVerticalPadding: 12,
  );

  // ─── Dialog ──────────────────────────────────────────
  static final DialogThemeData _dialogTheme = DialogThemeData(
    backgroundColor: VeilColors.surface,
    elevation:       8,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    titleTextStyle: const TextStyle(
      color: VeilColors.textPrimary,
      fontSize: 20,
      fontWeight: FontWeight.w600,
    ),
    contentTextStyle: const TextStyle(
      color: VeilColors.textSecondary,
      fontSize: 14,
    ),
  );

  // ─── Snack Bar ───────────────────────────────────────
  static final SnackBarThemeData _snackBarTheme = SnackBarThemeData(
    backgroundColor: VeilColors.surfaceElevated,
    contentTextStyle: const TextStyle(color: VeilColors.textPrimary, fontSize: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    behavior: SnackBarBehavior.floating,
    elevation: 4,
  );
}
