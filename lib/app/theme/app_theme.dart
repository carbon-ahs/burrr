import 'package:flutter/material.dart';

/// Builds the app's light and dark themes from one seed color.
abstract final class AppTheme {
  static const Color _seedColor = Color(0xFF00796B);

  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seedColor,
        brightness: brightness,
      ),
    );
  }
}
