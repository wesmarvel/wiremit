import 'package:flutter/widgets.dart';

abstract final class LaunchIntroTokens {
  /// The toss that brings the coins in from the distance.
  static const arrival = Duration(milliseconds: 900);

  /// The coins close into the logo and the wordmark joins them.
  static const lockup = Duration(milliseconds: 650);

  /// The finished logo holds before it moves on.
  static const hold = Duration(milliseconds: 350);

  /// The coins fly into the sign-in screen's logo as the intro clears.
  static const landing = Duration(milliseconds: 900);

  /// With no logo beneath to land on, the intro fades to the app instead.
  static const exit = Duration(milliseconds: 320);

  /// If the app is still opening by now, the intro gives way to the app's own
  /// loading state rather than hold the user any longer.
  static const maximumWait = Duration(seconds: 6);

  static const backgroundLeft = Color(0xff00272f);
  static const backgroundRight = Color(0xff194852);
  static const wordmark = Color(0xfffcfdfd);
  static const tagline = Color(0xffc9d8dc);

  /// The gap between the mark and the wordmark, in coin radii, as in the logo.
  static const wordmarkGap = 0.27;

  /// The width of the wordmark and of the tagline beneath it, in coin radii.
  static const wordmarkWidth = 4.35;
}
