import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const Color navy = Color(0xFF101225);
  static const Color panel = Color(0xFF1B1E36);
  static const Color violet = Color(0xFF9875FF);
  static const Color coral = Color(0xFFFF806D);
  static const Color muted = Color(0xFF999BB5);
  static const Color white = Color(0xFFF6F3FF);

  static ThemeData get dark => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: navy,
    fontFamily: 'Roboto',
    colorScheme: ColorScheme.fromSeed(
      seedColor: violet,
      brightness: Brightness.dark,
    ),
  );
}
