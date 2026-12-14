import 'package:flutter/widgets.dart';

abstract final class WmTokens {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const gutter = 20.0;
  static const maxContentWidth = 580.0;

  static const fieldRadius = 8.0;
  static const cardRadius = 12.0;
  static const pillRadius = 999.0;
  static const touchTarget = 48.0;
  static const buttonHeight = 52.0;
  static const iconSize = 24.0;
  static const iconStroke = 1.5;

  static const motion = Duration(milliseconds: 200);
  static const motionCurve = Curves.easeOut;

  static Duration motionOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : motion;
}
