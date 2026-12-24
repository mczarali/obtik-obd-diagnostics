import 'package:flutter/material.dart';

/// Obtik modern otomotiv kokpit tema ve WCAG 2.2 AA doğrulamalı renk paleti.
class ObtikTheme {
  static const Color obsidianBg = Color(0xFF0A0E17);
  static const Color surfaceCard = Color(0xFF121A2A);
  static const Color surfaceElevated = Color(0xFF1A253B);
  static const Color surfaceToast = Color(0xFF1E293B);
  static const Color borderSubtle = Color(0xFF23324D);
  static const Color borderInput = Color(0xFF64748B);
  static const Color electricCyan = Color(0xFF00E5FF);
  static const Color emeraldMint = Color(0xFF10B981);
  static const Color warningAmber = Color(0xFFF59E0B);
  static const Color criticalRed = Color(0xFFEF4444);
  static const Color criticalFill = Color(0xFFB91C1C);
  static const Color criticalText = Color(0xFFF87171);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textMuted = Color(0xFF94A3B8);

  static ThemeData buildDarkTheme() {
    const scheme = ColorScheme.dark(
      primary: electricCyan,
      onPrimary: obsidianBg,
      secondary: emeraldMint,
      onSecondary: obsidianBg,
      surface: surfaceCard,
      onSurface: textPrimary,
      surfaceContainerHighest: surfaceElevated,
      error: criticalFill,
      onError: Colors.white,
      outline: borderInput,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: obsidianBg,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: obsidianBg,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: electricCyan,
          foregroundColor: obsidianBg,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: electricCyan,
          side: const BorderSide(color: borderInput),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        hintStyle: const TextStyle(color: textMuted),
        labelStyle: const TextStyle(color: textMuted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderInput),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: electricCyan, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
    );
  }
}
