import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/wiremit.dart';
import 'package:wm_ui/wm_ui.dart';

import 'support/ui_harness.dart';

void _phone(WidgetTester tester, {double width = 390}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUpAll(useHostSqlite);

  testWidgets(
    'dashboard shows a retry action and restores content when it works',
    (tester) async {
      _phone(tester);
      final harness = UiHarness();
      addTearDown(harness.close);
      harness.controls.failDashboard = true;

      await tester.pumpWidget(harness.app());
      harness.dashboard.add(const DashboardRequested());
      await tester.pumpAndSettle();

      expect(find.text('Dashboard unavailable'), findsOneWidget);
      harness.controls.failDashboard = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard unavailable'), findsNothing);
      expect(find.text('USD 1,240.50'), findsOneWidget);
      await tester.tap(find.byTooltip('Hide balance'));
      await tester.pumpAndSettle();
      expect(find.text('USD 1,240.50'), findsNothing);
      expect(
        harness.database.dashboardState('card-4417').preferences.balanceHidden,
        isTrue,
      );
    },
  );

  testWidgets(
    'wallet confirmation persists the card and updates the dashboard',
    (tester) async {
      _phone(tester);
      final harness = UiHarness();
      addTearDown(harness.close);

      await tester.pumpWidget(harness.app());
      harness.dashboard.add(const DashboardRequested());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(WmWalletButton));
      await tester.pumpAndSettle();

      expect(find.text('Confirm it’s you'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify and add card'));
      await tester.pumpAndSettle();

      expect(find.text('Card added'), findsOneWidget);
      await tester.tap(find.text('Back to card'));
      await tester.pumpAndSettle();
      expect(find.text('In Google Wallet'), findsOneWidget);
      expect(find.byType(WmWalletButton), findsNothing);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('In Google Wallet'), findsOneWidget);
    },
  );

  testWidgets(
    'identity shows the selfie step and removes the draft when leaving',
    (tester) async {
      _phone(tester);
      final harness = UiHarness();
      addTearDown(harness.close);

      await tester.pumpWidget(harness.app());
      harness.dashboard.add(const DashboardRequested());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify your identity'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3 · Identity document'), findsOneWidget);
      expect(find.text('Upload a file'), findsOneWidget);

      harness.identity.add(
        IdentityDocumentCaptured(
          fileName: 'sample.pdf',
          bytes: Uint8List.fromList('%PDF-sample'.codeUnits),
          source: DocumentSource.upload,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Document ready'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 3 · Liveness'), findsOneWidget);
      expect(find.text('Simulated preview'), findsOneWidget);
      expect(harness.database.readCapture(), isNotNull);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(harness.database.readCapture(), isNull);
    },
  );

  testWidgets(
    'identity completes the selfie prompts and submits from the review screen',
    (tester) async {
      _phone(tester);
      final harness = UiHarness(fastLiveness: true);
      addTearDown(harness.close);

      await tester.pumpWidget(harness.app());
      harness.dashboard.add(const DashboardRequested());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify your identity'));
      await tester.pumpAndSettle();
      harness.identity.add(
        IdentityDocumentCaptured(
          fileName: 'sample.pdf',
          bytes: Uint8List.fromList('%PDF-sample'.codeUnits),
          source: DocumentSource.upload,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start selfie check'));
      await tester.pump();

      for (
        var completed = 1;
        completed <= LivenessPrompt.values.length;
        completed++
      ) {
        await tester.pump(const Duration(milliseconds: 1450));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump(const Duration(milliseconds: 40));
        await tester.pump();
        expect(harness.identity.state.liveness?.completed, completed);
      }

      await tester.pumpAndSettle();
      expect(find.text('Check your photos'), findsOneWidget);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(find.text('Submitted'), findsOneWidget);
      expect(harness.database.readCapture(), isNull);
      expect(harness.database.identityStatus, IdentityStatus.inReview);
    },
  );

  testWidgets(
    'dashboard and card screens lay out at 360 pixels with 200% text',
    (tester) async {
      _phone(tester, width: 360);
      final harness = UiHarness();
      addTearDown(harness.close);

      await tester.pumpWidget(
        harness.app(textScale: 2, themeMode: ThemeMode.dark),
      );
      harness.dashboard.add(const DashboardRequested());
      await tester.pumpAndSettle();
      expect(find.text('Available balance'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Manage'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage'));
      await tester.pumpAndSettle();
      expect(find.text('Your card'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('card controls and theme selection write to the local store', (
    tester,
  ) async {
    _phone(tester);
    final harness = UiHarness();
    addTearDown(harness.close);

    await tester.pumpWidget(harness.app());
    harness.dashboard.add(const DashboardRequested());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Freeze'));
    await tester.pumpAndSettle();
    expect(find.text('Frozen'), findsOneWidget);
    expect(harness.database.cardControls('card-4417').frozen, isTrue);
    await tester.tap(find.text('Unfreeze'));
    await tester.pumpAndSettle();
    expect(harness.database.cardControls('card-4417').frozen, isFalse);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      harness.database.dashboardState('card-4417').preferences.theme,
      ThemePreference.dark,
    );
  });
}
