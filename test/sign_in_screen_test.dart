import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/src/ui/screens/sign_in_screen.dart';
import 'package:wiremit/wiremit.dart';
import 'package:wm_ui/wm_ui.dart';

const _account = DemoAccount(name: 'Test Person', email: 'test@wiremit.test');
const _demo = (email: 'test@wiremit.test', password: 'right');

/// The sign-in screen on a phone, with motion reduced so the logo holds still
/// and the form is shown at once.
Widget _screen(
  AuthBloc auth, {
  double textScale = 1,
  ({String email, String password})? demo = _demo,
}) => BlocProvider.value(
  value: auth,
  child: MaterialApp(
    theme: WmTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: true,
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: SignInScreen(demo: demo),
  ),
);

void _usePhone(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _fill(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byKey(const ValueKey('sign-in-email')), email);
  await tester.enterText(
    find.byKey(const ValueKey('sign-in-password')),
    password,
  );
}

void main() {
  late List<(String, String)> attempts;
  late AuthBloc auth;

  // The bloc is made inside each test, so its work runs on the test's clock.
  void makeAuth() {
    attempts = [];
    auth = AuthBloc((email, password) async {
      attempts.add((email, password));
      return password == 'right' ? _account : null;
    });
  }

  testWidgets('signing in sends the entered details', (tester) async {
    _usePhone(tester, const Size(390, 844));
    makeAuth();
    await tester.pumpWidget(_screen(auth));
    expect(find.text('Welcome to Wiremit'), findsOneWidget);

    await _fill(tester, 'test@wiremit.test', 'right');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(attempts, [('test@wiremit.test', 'right')]);
    expect(auth.state.phase, AuthPhase.signedIn);
    unawaited(auth.close());
  });

  testWidgets('wrong details are reported under the fields', (tester) async {
    _usePhone(tester, const Size(390, 844));
    makeAuth();
    await tester.pumpWidget(_screen(auth));

    await _fill(tester, 'test@wiremit.test', 'wrong');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
    expect(auth.state.phase, AuthPhase.signedOut);
    unawaited(auth.close());
  });

  testWidgets('empty fields say what is missing and send nothing', (
    tester,
  ) async {
    _usePhone(tester, const Size(390, 844));
    makeAuth();
    await tester.pumpWidget(_screen(auth));

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(attempts, isEmpty);
    unawaited(auth.close());
  });

  testWidgets('the demo account fills in the form', (tester) async {
    _usePhone(tester, const Size(390, 844));
    makeAuth();
    await tester.pumpWidget(_screen(auth));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your password.'), findsOneWidget);

    expect(find.text('Demo account'), findsOneWidget);
    await tester.ensureVisible(find.text('Fill in'));
    await tester.tap(find.text('Fill in'));
    await tester.pump();
    expect(find.text('Enter your password.'), findsNothing);

    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(attempts, [('test@wiremit.test', 'right')]);
    expect(auth.state.phase, AuthPhase.signedIn);
    unawaited(auth.close());
  });

  testWidgets('without demo details no demo account is offered', (
    tester,
  ) async {
    _usePhone(tester, const Size(390, 844));
    makeAuth();
    await tester.pumpWidget(_screen(auth, demo: null));

    expect(find.text('Demo account'), findsNothing);
    expect(find.text('Fill in'), findsNothing);
    unawaited(auth.close());
  });

  testWidgets('the password can be shown and hidden again', (tester) async {
    _usePhone(tester, const Size(390, 844));
    makeAuth();
    await tester.pumpWidget(_screen(auth));
    bool obscured() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('sign-in-password')),
            matching: find.byType(EditableText),
          ),
        )
        .obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(obscured(), isTrue);
    unawaited(auth.close());
  });

  testWidgets('the form fits a narrow screen at 200% text', (tester) async {
    _usePhone(tester, const Size(360, 740));
    makeAuth();
    await tester.pumpWidget(_screen(auth, textScale: 2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in').hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('Fill in'));
    await tester.pumpAndSettle();
    expect(find.text('Fill in').hitTestable(), findsOneWidget);
    unawaited(auth.close());
  });
}
