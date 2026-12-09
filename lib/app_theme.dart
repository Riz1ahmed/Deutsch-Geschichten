import 'package:flutter/material.dart';

ThemeData buildAppTheme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff3d91c4),
    brightness: brightness,
  );
  final text = ThemeData(brightness: brightness).textTheme;
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  return ThemeData(
    colorScheme: colors,
    scaffoldBackgroundColor: brightness == Brightness.light
        ? const Color(0xfff6f9fc)
        : colors.surface,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    dialogTheme: DialogThemeData(
      shape: shape,
      backgroundColor: colors.surfaceContainerHigh,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.titleLarge?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: text.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: shape.copyWith(borderRadius: BorderRadius.circular(10)),
      insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      backgroundColor: colors.inverseSurface,
      contentTextStyle: text.bodyMedium?.copyWith(
        color: colors.onInverseSurface,
      ),
    ),
  );
}
