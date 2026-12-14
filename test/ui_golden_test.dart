import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wm_ui/wm_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('packages/wm_ui/Poppins');
    for (final weight in ['Regular', 'Medium', 'SemiBold']) {
      loader.addFont(
        rootBundle.load('packages/wm_ui/fonts/Poppins-$weight.ttf'),
      );
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  for (final (label, theme) in [
    ('light', WmTheme.light),
    ('dark', WmTheme.dark),
  ]) {
    testWidgets('card tile in $label mode', (tester) async {
      const tileKey = ValueKey('card-tile-golden');
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: tileKey,
                child: SizedBox(
                  width: 340,
                  child: WmCardTile(
                    name: 'Wiremit Visa',
                    lastFour: '4417',
                    status: const WmStatusChip(
                      label: 'In Google Wallet',
                      tone: WmStatusTone.success,
                    ),
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(WmCardTile)).height, lessThan(100));
      await expectLater(
        find.byKey(tileKey),
        matchesGoldenFile('goldens/card_tile_$label.png'),
      );
    });

    // Reduced motion holds the coins in one turned pose, which makes the 3D
    // rendering comparable frame to frame.
    testWidgets('coin loader in $label mode', (tester) async {
      const loaderKey = ValueKey('coin-loader-golden');
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Center(
                child: RepaintBoundary(
                  key: loaderKey,
                  child: ColoredBox(
                    color: theme.scaffoldBackgroundColor,
                    child: const Padding(
                      padding: EdgeInsets.all(WmTokens.lg),
                      child: WmCoinLoader(message: 'Opening Wiremit'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(loaderKey),
        matchesGoldenFile('goldens/coin_loader_$label.png'),
      );
    });
  }

  test('semantic text and surface colors meet AA contrast', () {
    for (final colors in [WmPalette.light, WmPalette.dark]) {
      final pairs = [
        (colors.ink, colors.background),
        (colors.ink, colors.surface),
        (colors.secondaryInk, colors.background),
        (colors.secondaryInk, colors.surface),
        (colors.secondaryInk, colors.softSurface),
        (colors.onPrimary, colors.primary),
        (colors.onPrimary, colors.primaryPressed),
        (colors.primary, colors.background),
        (colors.primary, colors.surface),
        (colors.success, colors.successSurface),
        (colors.warning, colors.warningSurface),
        (colors.error, colors.errorSurface),
        (colors.error, colors.background),
        (WmPalette.cardInk, WmPalette.cardStart),
        (WmPalette.cardSecondaryInk, WmPalette.cardStart),
      ];
      for (final (foreground, background) in pairs) {
        final values = [
          foreground.computeLuminance(),
          background.computeLuminance(),
        ]..sort();
        final ratio = (values.last + .05) / (values.first + .05);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason: '$foreground on $background',
        );
      }
    }
  });
}
