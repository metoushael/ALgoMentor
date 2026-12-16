import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Couleurs et formes du design system fourni.
class C {
  static const primary = Color(0xFF7C5800);
  static const amber = Color(0xFFF7B731);
  static const onAmber = Color(0xFF271900);
  static const bg = Color(0xFFF6F4EF);
  static const card = Colors.white;
  static const container = Color(0xFFEFECE4);
  static const text = Color(0xFF1F1B14);
  static const text2 = Color(0xFF504534);
  static const outline = Color(0xFFD4C4AE);
  static const blush = Color(0xFFF8E1E4);
  static const lavender = Color(0xFFE5DDF9);
  static const sand = Color(0xFFDDD3C6);
  static const olive = Color(0xFFD6ED7E);
  static const errorBox = Color(0xFFFFDAD6);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.amber).copyWith(
    primary: C.primary,
    onPrimary: Colors.white,
    primaryContainer: C.amber,
    onPrimaryContainer: C.onAmber,
    surface: C.bg,
    onSurface: C.text,
    outlineVariant: C.outline,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final body = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .apply(bodyColor: C.text, displayColor: C.text);
  final title = GoogleFonts.rubik(fontWeight: FontWeight.w600, color: C.text);
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    textTheme: body.copyWith(
      headlineMedium: title.copyWith(fontSize: 28),
      titleLarge: title.copyWith(fontSize: 22),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: C.bg,
      scrolledUnderElevation: 0,
      titleTextStyle: title.copyWith(fontSize: 22),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.amber,
        foregroundColor: C.onAmber,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: C.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: C.outline),
      ),
    ),
  );
}
