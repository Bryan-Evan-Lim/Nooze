// lib/theme.dart
// Minimalist light theme — warm off-white base, deep slate accent,
// coral for actions, generous whitespace, clean typography.

import 'package:flutter/material.dart';

class NoozeTheme {
  // ── Palette ──────────────────────────────────────────────────────
  // Base
  static const Color background     = Color(0xFFF7F6F3); // warm off-white
  static const Color surface        = Color(0xFFFFFFFF); // pure white cards
  static const Color surfaceVariant = Color(0xFFF0EFEb); // slightly warm grey

  // Accent — deep slate blue
  static const Color accent         = Color(0xFF2D3561); // deep navy-slate
  static const Color accentLight    = Color(0xFFE8E9F3); // accent tint bg
  static const Color accentMid      = Color(0xFF5C6BC0); // mid slate for tags

  // Action — warm coral (only for alarm/task CTA)
  static const Color coral          = Color(0xFFE8604C); // warm coral-red
  static const Color coralLight     = Color(0xFFFDEDEB); // coral tint

  // Utility
  static const Color success        = Color(0xFF3D8B6E); // muted green
  static const Color divider        = Color(0xFFE8E7E3); // warm divider
  static const Color textPrimary    = Color(0xFF1A1A2E); // near-black
  static const Color textSecondary  = Color(0xFF7A7A8C); // warm grey
  static const Color danger         = Color(0xFFE8604C);

  // ── Context helpers (keep same API as before) ─────────────────────
  static Color bg(BuildContext ctx)      => background;
  static Color surf(BuildContext ctx)    => surface;
  static Color surfVar(BuildContext ctx) => surfaceVariant;
  static Color div(BuildContext ctx)     => divider;
  static Color textPri(BuildContext ctx) => textPrimary;
  static Color textSec(BuildContext ctx) => textSecondary;
  static Color accSoft(BuildContext ctx) => accentLight;

  // ── Theme ─────────────────────────────────────────────────────────
  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.light(
          primary: accent,
          onPrimary: Colors.white,
          secondary: coral,
          onSecondary: Colors.white,
          error: danger,
          onError: Colors.white,
          surface: surface,
          onSurface: textPrimary,
        ),
        // ── AppBar ────────────────────────────────────────────────
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
          iconTheme: IconThemeData(color: textPrimary),
        ),
        // ── Cards ─────────────────────────────────────────────────
        cardTheme: CardThemeData(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
            side: BorderSide(color: divider, width: 1),
          ),
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        ),
        // ── Filled button (main CTA) ──────────────────────────────
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            textStyle: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3,
            ),
            elevation: 0,
          ),
        ),
        // ── Outlined button ───────────────────────────────────────
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: textPrimary,
            side: const BorderSide(color: divider),
            minimumSize: const Size.fromHeight(54),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(14)),
            ),
            textStyle: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        // ── Switch ────────────────────────────────────────────────
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? accent : Colors.white),
          trackColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? accentLight : divider),
          trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? accent : divider),
        ),
        // ── Input ─────────────────────────────────────────────────
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: surfaceVariant,
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: divider),
          ),
          enabledBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: divider),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: accent, width: 2),
          ),
          labelStyle: const TextStyle(color: textSecondary),
          hintStyle: const TextStyle(color: textSecondary),
          counterStyle: const TextStyle(color: textSecondary),
        ),
        // ── FAB ───────────────────────────────────────────────────
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
        ),
        // ── Dialog ────────────────────────────────────────────────
        dialogTheme: DialogThemeData(
          backgroundColor: surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          elevation: 0,
        ),
        // ── Divider ───────────────────────────────────────────────
        dividerTheme: const DividerThemeData(
            color: divider, thickness: 1, space: 1),
        // ── Text ──────────────────────────────────────────────────
        textTheme: const TextTheme(
          displayLarge:  TextStyle(color: textPrimary, fontSize: 72, fontWeight: FontWeight.w800, letterSpacing: -4),
          displayMedium: TextStyle(color: textPrimary, fontSize: 48, fontWeight: FontWeight.w800, letterSpacing: -2),
          headlineLarge: TextStyle(color: textPrimary, fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -1),
          headlineMedium:TextStyle(color: textPrimary, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5),
          titleLarge:    TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
          titleMedium:   TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w500),
          bodyLarge:     TextStyle(color: textPrimary, fontSize: 16, height: 1.5),
          bodyMedium:    TextStyle(color: textSecondary, fontSize: 14, height: 1.5),
          labelLarge:    TextStyle(color: textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.8),
        ),
      );
}
