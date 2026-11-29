import 'package:flutter/material.dart';

import 'tokens.dart';

const fontFamily = 'Outfit';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.pine,
    primary: Palette.pine,
    onPrimary: Colors.white,
    secondary: Palette.clay,
    surface: Palette.surface,
    onSurface: Palette.ink,
    error: Palette.high,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: fontFamily);
  final text = base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink);
  const field = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radii.md),
    borderSide: BorderSide(color: Palette.lineStrong),
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return base.copyWith(
    scaffoldBackgroundColor: Palette.paper,
    textTheme: text.copyWith(
      displaySmall: text.displaySmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -1.2, height: 1.05),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.8, height: 1.1),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.3),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.55),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.5, color: Palette.inkSoft),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: .2),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Palette.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Color(0xCCFFFFFF),
      border: field,
      enabledBorder: field,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radii.md),
        borderSide: BorderSide(color: Palette.pine, width: 1.6),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      labelStyle: TextStyle(color: Palette.muted),
      helperStyle: TextStyle(color: Palette.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        backgroundColor: Palette.pine,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 15),
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        foregroundColor: Palette.pine,
        side: const BorderSide(color: Palette.lineStrong),
        backgroundColor: const Color(0x66FFFFFF),
        textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600, fontSize: 15),
        shape: buttonShape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: Palette.pine,
        textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: const ChipThemeData(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      selectedColor: Palette.pine,
      backgroundColor: Color(0xB3FFFFFF),
      side: BorderSide(color: Palette.lineStrong),
      labelStyle: TextStyle(fontFamily: fontFamily, color: Palette.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.sm)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xE6FFFDF9),
      indicatorColor: Palette.sageWash,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: fontFamily, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: Palette.sageWash,
      selectedIconTheme: IconThemeData(color: Palette.pine),
      unselectedIconTheme: IconThemeData(color: Palette.muted),
      selectedLabelTextStyle: TextStyle(fontFamily: fontFamily, color: Palette.pine, fontWeight: FontWeight.w600),
      unselectedLabelTextStyle: TextStyle(fontFamily: fontFamily, color: Palette.muted),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, space: 32),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Palette.pine,
      linearTrackColor: Palette.sageWash,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.pineDeep,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radii.lg)),
    ),
  );
}
