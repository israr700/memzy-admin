import 'package:flutter/material.dart';

/// Memzy "Neon Pop" colours – same family as the user app, orange accent for admin.
class C {
  static const bg = Color(0xFF0D0E12);
  static const card = Color(0xFF17191F);
  static const card2 = Color(0xFF20232B);
  static const line = Color(0xFF2A2D36);
  static const ink = Color(0xFFF4F6F0);
  static const sub = Color(0xFF9CA1AD);
  static const muted = Color(0xFF6B707C);
  static const lime = Color(0xFFC8F560);
  static const orange = Color(0xFFFF7A1A);
  static const red = Color(0xFFFF4D5E);
  static const blue = Color(0xFF4FC3F7);
  static const night = Color(0xFF0D0E12);

  static ThemeData theme() {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.dark);
    return base.copyWith(
      scaffoldBackgroundColor: bg,
      colorScheme: base.colorScheme.copyWith(primary: lime, secondary: orange, surface: card, onPrimary: night, error: red),
      appBarTheme: const AppBarTheme(backgroundColor: bg, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
          titleTextStyle: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w800)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card2,
        hintStyle: const TextStyle(color: muted),
        labelStyle: const TextStyle(color: sub),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: lime, width: 1.4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? night : sub),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? lime : card2),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating, backgroundColor: card2, contentTextStyle: TextStyle(color: ink)),
      dividerColor: line,
    );
  }
}
