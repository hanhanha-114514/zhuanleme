import 'package:flutter/material.dart';

abstract final class AppColors {
  static const mint = Color(0xFF62E6A7);
  static const mintStrong = Color(0xFF24C77A);
  static const sky = Color(0xFF78B7FF);
  static const ink = Color(0xFF111418);
  static const night = Color(0xFF080B10);
  static const lightSurface = Color(0xFFF3F6F8);
}

ThemeData buildLightTheme() => _buildTheme(
  brightness: Brightness.light,
  surface: AppColors.lightSurface,
  text: AppColors.ink,
);

ThemeData buildDarkTheme() => _buildTheme(
  brightness: Brightness.dark,
  surface: AppColors.night,
  text: const Color(0xFFF5F7FA),
);

ThemeData _buildTheme({
  required Brightness brightness,
  required Color surface,
  required Color text,
}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.mintStrong,
    brightness: brightness,
    surface: surface,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: surface,
    fontFamilyFallback: const ['Microsoft YaHei UI', 'Noto Sans SC'],
    textTheme: ThemeData(
      brightness: brightness,
    ).textTheme.apply(bodyColor: text, displayColor: text),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.045),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
