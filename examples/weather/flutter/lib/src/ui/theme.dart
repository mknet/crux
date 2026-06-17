import 'package:flutter/material.dart';

ThemeData weatherTheme({required Brightness brightness}) {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF6650A4),
    brightness: brightness,
  );

  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    cardTheme: CardThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 4,
    ),
  );
}
