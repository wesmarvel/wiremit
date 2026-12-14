import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/src/ui/constants/launch_intro_tokens.dart';
import 'package:wiremit/src/ui/screens/launch_intro.dart';
import 'package:wm_ui/wm_ui.dart';

Widget _application(VoidCallback onPressed) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: onPressed,
        child: const Text('Dashboard action'),
      ),
    ),
  ),
);

const _logoKey = ValueKey('logo-beneath');

/// A screen with a launch logo for the intro to land on, which records the
/// stages the intro reports.
Widget _landingScreen(List<LaunchStage> stages) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) {
        final stage = LaunchHandoff.maybeOf(context)?.stage;
        if (stage != null && (stages.isEmpty || stages.last != stage)) {
          stages.add(stage);
        }
        return const Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: EdgeInsets.only(top: 80),
            child: WiremitLaunchLogo(key: _logoKey, size: 200),
          ),
        );
      },
    ),
  ),
);

/// Pumps frames a twentieth of a second apart, as a running app would, so the
/// intro's ticker sees time pass steadily rather than in one jump.
Future<void> _play(WidgetTester tester, Duration total) async {
  const step = Duration(milliseconds: 50);
  for (var played = Duration.zero; played < total; played += step) {
    await tester.pump(step);
  }
}

const _margin = Duration(milliseconds: 200);
final _intro = find.byKey(const ValueKey('launch-intro'));

double _logoOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find.descendant(of: find.byKey(_logoKey), matching: find.byType(Opacity)),
    )
    .opacity;

/// When the coins close into the logo, if the app is ready from the start.
const _lockupStart = Duration(milliseconds: 2300);

void main() {
  testWidgets('the intro offers no way to skip it and holds the app back', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      WiremitLaunchIntro(child: _application(() => presses++)),
    );
    await _play(tester, const Duration(seconds: 1));

    expect(_intro, findsOneWidget);
    expect(find.text('Skip intro'), findsNothing);
    expect(
      find.descendant(of: _intro, matching: find.byType(ButtonStyleButton)),
      findsNothing,
    );
    await tester.tapAt(tester.getCenter(find.text('Dashboard action')));
    expect(presses, 0);
  });

  testWidgets(
    'with no logo beneath, the coins form the logo and the intro fades',
    (tester) async {
      await tester.pumpWidget(WiremitLaunchIntro(child: _application(() {})));

      await _play(tester, _lockupStart - _margin);
      expect(find.text('wiremit'), findsNothing);

      await _play(tester, _margin + LaunchIntroTokens.lockup);
      expect(find.text('wiremit'), findsOneWidget);
      expect(find.text('smart money solutions'), findsOneWidget);
      expect(find.text('Dashboard action').hitTestable(), findsNothing);

      await _play(
        tester,
        LaunchIntroTokens.hold + LaunchIntroTokens.exit + _margin,
      );
      expect(_intro, findsNothing);
      expect(find.text('Dashboard action').hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'the coins fly into the logo beneath, which then takes their place',
    (tester) async {
      final stages = <LaunchStage>[];
      await tester.pumpWidget(
        WiremitLaunchIntro(child: _landingScreen(stages)),
      );
      final landing =
          _lockupStart + LaunchIntroTokens.lockup + LaunchIntroTokens.hold;

      await _play(tester, landing + _margin);
      expect(_intro, findsOneWidget);
      expect(_logoOpacity(tester), 0);
      expect(stages, [LaunchStage.covering, LaunchStage.revealing]);

      // Just before touching down, the intro's coins sit on the logo.
      await _play(tester, LaunchIntroTokens.landing - _margin * 1.25);
      final coins = tester.getRect(
        find.byKey(const ValueKey('launch-intro-coins')),
      );
      final logo = tester.getRect(find.byKey(_logoKey));
      expect((coins.center - logo.center).distance, lessThan(2));
      expect(coins.width, closeTo(logo.width, 2));

      await _play(tester, _margin * 2);
      expect(_intro, findsNothing);
      expect(_logoOpacity(tester), 1);
      expect(stages.last, LaunchStage.landed);
    },
  );

  testWidgets('the logo forms at the first rest after the app is ready', (
    tester,
  ) async {
    var ready = false;
    late StateSetter update;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return WiremitLaunchIntro(ready: ready, child: _application(() {}));
        },
      ),
    );

    await _play(tester, const Duration(seconds: 3));
    expect(find.text('wiremit'), findsNothing);

    update(() => ready = true);
    await _play(tester, WmCoinPose.cycle);
    expect(find.text('wiremit'), findsOneWidget);
    expect(_intro, findsOneWidget);
  });

  testWidgets(
    'an app still opening at the time limit gets the screen without a logo',
    (tester) async {
      await tester.pumpWidget(
        WiremitLaunchIntro(ready: false, child: _application(() {})),
      );

      await _play(tester, LaunchIntroTokens.maximumWait - _margin);
      expect(_intro, findsOneWidget);
      expect(find.text('wiremit'), findsNothing);

      await _play(tester, _margin * 2 + LaunchIntroTokens.exit);
      expect(_intro, findsNothing);
      expect(find.text('Dashboard action').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('the system reduce-motion preference goes straight to the app', (
    tester,
  ) async {
    final stages = <LaunchStage>[];
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: WiremitLaunchIntro(child: _landingScreen(stages)),
      ),
    );
    expect(_intro, findsNothing);
    expect(_logoOpacity(tester), 1);
    expect(stages, [LaunchStage.landed]);
    // Nothing is left animating: neither the intro nor the logo ticks.
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });
}
