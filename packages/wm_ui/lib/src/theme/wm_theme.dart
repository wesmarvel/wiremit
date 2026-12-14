import 'package:flutter/material.dart';

import '../constants/wm_tokens.dart';
import 'wm_palette.dart';

abstract final class WmTheme {
  static final light = _build(WmPalette.light, Brightness.light);
  static final dark = _build(WmPalette.dark, Brightness.dark);

  static ThemeData _build(WmPalette colors, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.primary,
          brightness: brightness,
        ).copyWith(
          primary: colors.primary,
          onPrimary: colors.onPrimary,
          primaryContainer: colors.successSurface,
          onPrimaryContainer: colors.success,
          secondary: colors.secondaryInk,
          onSecondary: colors.background,
          secondaryContainer: colors.softSurface,
          onSecondaryContainer: colors.ink,
          surface: colors.surface,
          onSurface: colors.ink,
          onSurfaceVariant: colors.secondaryInk,
          outline: colors.outline,
          outlineVariant: colors.border,
          error: colors.error,
          errorContainer: colors.errorSurface,
          onErrorContainer: colors.error,
        );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Poppins',
      package: 'wm_ui',
      scaffoldBackgroundColor: colors.background,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    final type = base.textTheme;
    final text = type
        .copyWith(
          displaySmall: type.displaySmall?.copyWith(
            fontSize: 32,
            height: 40 / 32,
            fontWeight: FontWeight.w600,
            letterSpacing: -.6,
          ),
          headlineSmall: type.headlineSmall?.copyWith(
            fontSize: 22,
            height: 28 / 22,
            fontWeight: FontWeight.w600,
            letterSpacing: -.2,
          ),
          titleLarge: type.titleLarge?.copyWith(
            fontSize: 22,
            height: 28 / 22,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: type.titleMedium?.copyWith(
            fontSize: 17,
            height: 24 / 17,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
          bodyMedium: type.bodyMedium?.copyWith(
            fontSize: 15,
            height: 22 / 15,
            letterSpacing: 0,
          ),
          bodySmall: type.bodySmall?.copyWith(
            fontSize: 13,
            height: 18 / 13,
            letterSpacing: 0,
          ),
          labelLarge: type.labelLarge?.copyWith(
            fontSize: 15,
            height: 20 / 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
          labelMedium: type.labelMedium?.copyWith(
            fontSize: 13,
            height: 18 / 13,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        )
        .apply(bodyColor: colors.ink, displayColor: colors.ink);

    final filledStyle =
        FilledButton.styleFrom(
          foregroundColor: colors.onPrimary,
          backgroundColor: colors.primary,
          disabledBackgroundColor: colors.softSurface,
          disabledForegroundColor: colors.secondaryInk,
          minimumSize: const Size(WmTokens.touchTarget, WmTokens.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: WmTokens.xl,
            vertical: WmTokens.md,
          ),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return colors.softSurface;
            }
            if (states.contains(WidgetState.pressed)) {
              return colors.primaryPressed;
            }
            return colors.primary;
          }),
        );

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarThemeData(
        backgroundColor: colors.background,
        foregroundColor: colors.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleMedium,
        toolbarHeight: 60,
      ),
      filledButtonTheme: FilledButtonThemeData(style: filledStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.primary,
          disabledForegroundColor: colors.secondaryInk,
          side: BorderSide(color: colors.outline),
          minimumSize: const Size(WmTokens.touchTarget, WmTokens.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: WmTokens.lg,
            vertical: WmTokens.md,
          ),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          disabledForegroundColor: colors.secondaryInk,
          minimumSize: const Size(WmTokens.touchTarget, WmTokens.touchTarget),
          shape: const StadiumBorder(),
          textStyle: text.labelLarge,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(WmTokens.fieldRadius),
        ),
        contentPadding: const EdgeInsets.all(WmTokens.lg),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: colors.background),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WmTokens.cardRadius),
        ),
      ),
    );
  }
}
