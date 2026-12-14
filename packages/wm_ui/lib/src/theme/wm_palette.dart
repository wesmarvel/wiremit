import 'package:flutter/material.dart';

final class WmPalette {
  const WmPalette({
    required this.background,
    required this.surface,
    required this.softSurface,
    required this.ink,
    required this.secondaryInk,
    required this.border,
    required this.outline,
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.success,
    required this.successSurface,
    required this.warning,
    required this.warningSurface,
    required this.error,
    required this.errorSurface,
  });

  final Color background;
  final Color surface;
  final Color softSurface;
  final Color ink;
  final Color secondaryInk;
  final Color border;
  final Color outline;
  final Color primary;
  final Color primaryPressed;
  final Color onPrimary;
  final Color success;
  final Color successSurface;
  final Color warning;
  final Color warningSurface;
  final Color error;
  final Color errorSurface;

  static const light = WmPalette(
    background: Color(0xfff4f6f2),
    surface: Color(0xfffcfdf9),
    softSurface: Color(0xffe7eee7),
    ink: Color(0xff172b21),
    secondaryInk: Color(0xff486155),
    border: Color(0xffd2dfd5),
    outline: Color(0xff627f6f),
    primary: Color(0xff0b5d43),
    primaryPressed: Color(0xff084834),
    onPrimary: Color(0xfffbfff9),
    success: Color(0xff19573c),
    successSurface: Color(0xffdcefe0),
    warning: Color(0xff6b4610),
    warningSurface: Color(0xfff8edcf),
    error: Color(0xff922c2d),
    errorSurface: Color(0xfffce9e6),
  );

  static const dark = WmPalette(
    background: Color(0xff101a14),
    surface: Color(0xff19271f),
    softSurface: Color(0xff25372c),
    ink: Color(0xfff1f8ef),
    secondaryInk: Color(0xffb1c7b7),
    border: Color(0xff395345),
    outline: Color(0xff89a595),
    primary: Color(0xff9be3b9),
    primaryPressed: Color(0xffb2efcb),
    onPrimary: Color(0xff102b1d),
    success: Color(0xffa8ebbc),
    successSurface: Color(0xff203e2c),
    warning: Color(0xffffd891),
    warningSurface: Color(0xff44351c),
    error: Color(0xffffb4ab),
    errorSurface: Color(0xff492b29),
  );

  static const cardStart = Color(0xff0e523d);
  static const cardEnd = Color(0xff102f25);
  static const cardInk = Color(0xfff4fff7);
  static const cardSecondaryInk = Color(0xffd0eee0);
  static const cardAccent = Color(0xffa8e4bd);

  /// The green of the Wiremit mark: the coin rings and the exchange arrows.
  static const brandGreen = Color(0xff4cb548);
}

extension WmThemeContext on BuildContext {
  WmPalette get wmColors => Theme.of(this).brightness == Brightness.dark
      ? WmPalette.dark
      : WmPalette.light;

  TextTheme get wmText => Theme.of(this).textTheme;
}
