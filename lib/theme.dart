import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Nom : (couleur d'accent, texte posé dessus, variante foncée).
const accents = {
  'Ambre': (Color(0xFFF7B731), Color(0xFF271900), Color(0xFF7C5800)),
  'Violet': (Color(0xFF8A3FFC), Colors.white, Color(0xFF6929C4)),
  'Olive': (Color(0xFF7B8F2C), Colors.white, Color(0xFF546500)),
  'Terre cuite': (Color(0xFF9C5B44), Colors.white, Color(0xFF84523E)),
  'Bleu': (Color(0xFF2F6FDB), Colors.white, Color(0xFF1D4FA8)),
};

class Prefs {
  const Prefs(
      {this.mode = 'Système',
      this.accent = 'Ambre',
      this.scale = 1,
      this.rate = 0.5,
      this.effects = 'Complets'});
  final String mode, accent, effects;
  final double scale, rate;

  Prefs copy(
          {String? mode,
          String? accent,
          double? scale,
          double? rate,
          String? effects}) =>
      Prefs(
          effects: effects ?? this.effects,
          mode: mode ?? this.mode,
          accent: accent ?? this.accent,
          scale: scale ?? this.scale,
          rate: rate ?? this.rate);

  static Future<Prefs> load() async {
    final p = await SharedPreferences.getInstance();
    final accent = p.getString('accent') ?? 'Ambre';
    return Prefs(
        mode: p.getString('mode') ?? 'Système',
        accent: accents.containsKey(accent) ? accent : 'Ambre',
        scale: p.getDouble('scale') ?? 1,
        rate: p.getDouble('rate') ?? 0.5,
        effects: p.getString('effects') ?? 'Complets');
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('mode', mode);
    await p.setString('accent', accent);
    await p.setDouble('scale', scale);
    await p.setDouble('rate', rate);
    await p.setString('effects', effects);
  }
}

final prefs = ValueNotifier(const Prefs());

/// Couleurs du design system, en clair et en sombre.
class C {
  static bool dark = false;
  static (Color, Color, Color) get _a => accents[prefs.value.accent]!;
  static Color get amber => _a.$1;
  static Color get onAmber => _a.$2;
  static Color get primary => dark ? _a.$1 : _a.$3;
  static Color get bg => dark ? const Color(0xFF16140F) : const Color(0xFFF6F4EF);
  static Color get card => dark ? const Color(0xFF232019) : Colors.white;
  static Color get container =>
      dark ? const Color(0xFF322E24) : const Color(0xFFEFECE4);
  static Color get text =>
      dark ? const Color(0xFFF2EEE4) : const Color(0xFF1F1B14);
  static Color get text2 =>
      dark ? const Color(0xFFCFC6B4) : const Color(0xFF504534);
  static Color get outline =>
      dark ? const Color(0xFF524A3B) : const Color(0xFFD4C4AE);
  static Color get errorBox =>
      dark ? const Color(0xFF5C1D18) : const Color(0xFFFFDAD6);
}

ThemeData buildTheme() {
  final brightness = C.dark ? Brightness.dark : Brightness.light;
  final scheme =
      ColorScheme.fromSeed(seedColor: C.amber, brightness: brightness).copyWith(
    primary: C.primary,
    onPrimary: C.dark ? C.onAmber : Colors.white,
    primaryContainer: C.amber,
    onPrimaryContainer: C.onAmber,
    surface: C.bg,
    onSurface: C.text,
    outlineVariant: C.outline,
  );
  final base = ThemeData(
      useMaterial3: true, brightness: brightness, colorScheme: scheme);
  final body = GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
      .apply(bodyColor: C.text, displayColor: C.text);
  final title = GoogleFonts.rubik(fontWeight: FontWeight.w600, color: C.text);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: C.outline),
  );
  return base.copyWith(
    scaffoldBackgroundColor: C.bg,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
    }),
    textTheme: body.copyWith(
      headlineMedium: title.copyWith(fontSize: 28),
      titleLarge: title.copyWith(fontSize: 22),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: C.bg,
      foregroundColor: C.text,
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
      border: border,
      enabledBorder: border,
    ),
  );
}
