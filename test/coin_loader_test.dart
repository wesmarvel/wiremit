import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wm_ui/wm_ui.dart';

Widget _loader({bool reducedMotion = false}) => MaterialApp(
  theme: WmTheme.light,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion),
    child: const Scaffold(
      body: Center(child: WmCoinLoader(message: 'Opening Wiremit')),
    ),
  ),
);

void main() {
  testWidgets('the loader shows and announces its message while it turns', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_loader());

    expect(find.text('Opening Wiremit'), findsOneWidget);
    expect(
      tester.getSemantics(find.byType(WmCoinLoader)),
      matchesSemantics(label: 'Opening Wiremit', isLiveRegion: true),
    );

    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    semantics.dispose();
  });

  testWidgets('with reduced motion the coins hold still', (tester) async {
    await tester.pumpWidget(_loader(reducedMotion: true));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    expect(find.text('Opening Wiremit'), findsOneWidget);
  });

  test('the coins rest in the logo arrangement between turns', () {
    final turn = WmCoinPose.turn.inMilliseconds / 1000;
    final cycle = WmCoinPose.cycle.inMilliseconds / 1000;
    expect(WmCoinPose.restingAt(turn / 2), isFalse);
    expect(WmCoinPose.restingAt(turn + 0.01), isTrue);
    expect(WmCoinPose.restingAt(cycle + turn / 2), isFalse);

    // At rest the coins are back where the logo has them, whatever the sway.
    final resting = WmCoinPose.exchange(cycle * 3 + turn + 0.1);
    for (final (coin, home) in [
      (resting.front, WmCoinPose.mark.front),
      (resting.back, WmCoinPose.mark.back),
    ]) {
      expect(coin.x, closeTo(home.x, 1e-9));
      expect(coin.y, closeTo(home.y, 1e-9));
      expect(coin.z, closeTo(home.z, 1e-9));
      expect(coin.spin, closeTo(0, 1e-9));
    }
  });

  test('the coins never pass through each other', () {
    // Each coin turns only about its own vertical axis, so a coin of radius 1
    // and thickness 0.15 turned by s reaches |sin s| + 0.075 in depth either
    // side of its centre. The pair is clear if the centres are more than two
    // radii apart, or if those depth reaches do not overlap.
    final turn = WmCoinPose.turn.inMilliseconds / 1000;
    for (var i = 0; i <= 2000; i++) {
      final pose = WmCoinPose.exchange(turn * i / 2000);
      final dx = pose.front.x - pose.back.x;
      final dy = pose.front.y - pose.back.y;
      final dz = pose.front.z - pose.back.z;
      final apart = dx * dx + dy * dy + dz * dz > 4;
      final reach =
          math.sin(pose.front.spin).abs() + math.sin(pose.back.spin).abs();
      expect(apart || dz.abs() > reach + 0.15, isTrue, reason: 'at $i');
    }
  });

  test('the resting logo keeps its coins in place, never over each other', () {
    // Only the coins' own turn, the tilt and the float change: the pair is
    // never turned, so the back coin keeps peeking out to the right and the
    // two never trade depth.
    for (var i = 0; i <= 600; i++) {
      final pose = WmCoinPose.idle(i / 20);
      expect(pose.yaw, 0);
      for (final (coin, home) in [
        (pose.front, WmCoinPose.mark.front),
        (pose.back, WmCoinPose.mark.back),
      ]) {
        expect(coin.x, home.x);
        expect(coin.z, home.z);
        // Turned so the faces part, and both the same way, so they stay
        // parallel and apart.
        expect(coin.spin, inInclusiveRange(0.1, 0.4));
      }
      expect(pose.front.spin, pose.back.spin);
    }
    expect(WmCoinPose.idle(0).pitch, WmCoinPose.still.pitch);
    expect(WmCoinPose.idle(0).front.spin, WmCoinPose.still.front.spin);
  });

  test('the arrival lands exactly on the logo arrangement', () {
    final landed = WmCoinPose.arrival(1);
    expect(landed.yaw, closeTo(0, 1e-9));
    expect(landed.depth, closeTo(0, 1e-9));
    expect(landed.lift, closeTo(0, 1e-9));
    expect(landed.front.x, WmCoinPose.mark.front.x);
    expect(landed.back.z, WmCoinPose.mark.back.z);
  });
}
