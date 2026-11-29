import 'package:flutter/material.dart';

import 'tokens.dart';

const fontFamily = 'Outfit';

/// Builds the Material theme for the current [Palette.dark] setting.
ThemeData buildTheme() {
  final brightness = Palette.dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.pine,
    brightness: brightness,
    primary: Palette.pine,
    onPrimary: Palette.onPine,
    secondary: Palette.clay,
    surface: Palette.surface,
    onSurface: Palette.ink,
    error: Palette.high,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: fontFamily, brightness: brightness);
  final text = base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink);
  final field = OutlineInputBorder(
    borderRadius: const BorderRadius.all(Radii.md),
    borderSide: BorderSide(color: Palette.lineStrong),
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  const label = TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 15);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.paper,
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -1.4, height: 1.04),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.9, height: 1.1),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.3),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.55),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.5, color: Palette.inkSoft),
    ),
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, foregroundColor: Palette.ink, elevation: 0, scrolledUnderElevation: 0),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.fieldFill,
      border: field,
      enabledBorder: field,
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radii.md),
        borderSide: BorderSide(color: Palette.pine, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      labelStyle: TextStyle(color: Palette.muted),
      helperStyle: TextStyle(color: Palette.muted),
      prefixIconColor: Palette.muted,
      suffixIconColor: Palette.muted,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        backgroundColor: Palette.pine,
        foregroundColor: Palette.onPine,
        textStyle: label,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        foregroundColor: Palette.pine,
        side: BorderSide(color: Palette.lineStrong),
        backgroundColor: Palette.fieldFill,
        textStyle: label,
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), foregroundColor: Palette.pine, textStyle: label),
    ),
    chipTheme: ChipThemeData(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      selectedColor: Palette.pine,
      backgroundColor: Palette.fieldFill,
      side: BorderSide(color: Palette.lineStrong),
      labelStyle: TextStyle(fontFamily: fontFamily, color: Palette.ink),
      checkmarkColor: Palette.onPine,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.sm)),
    ),
    checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Palette.sageWash,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontFamily: fontFamily, fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    dividerTheme: DividerThemeData(color: Palette.line, space: 32),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: Palette.pine, linearTrackColor: Palette.sageWash),
    snackBarTheme: SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: Palette.heroStart),
    dialogTheme: DialogThemeData(
      backgroundColor: Palette.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.lg)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: Palette.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.md)),
    ),
    dataTableTheme: DataTableThemeData(
      headingTextStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, color: Palette.ink),
      dataTextStyle: TextStyle(fontFamily: fontFamily, color: Palette.inkSoft),
    ),
  );
}
