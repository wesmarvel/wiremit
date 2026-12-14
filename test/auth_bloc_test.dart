import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/wiremit.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(useHostSqlite);

  test('SQLite seeds Wesley as the sole demo account', () async {
    final harness = UiHarness();
    addTearDown(harness.close);

    final credential = harness.database.demoCredential();
    expect(credential.account.name, 'Wesley Mambinge');
    expect(credential.account.email, 'wesley@wiremit.test');
    expect(
      await harness.repository.authenticate('someone@wiremit.test', 'wrong'),
      isNull,
    );
    expect(
      await harness.repository.authenticate(credential.account.email, 'wrong'),
      isNull,
    );
  });

  test('the README demo password signs in to the seeded account', () async {
    final harness = UiHarness();
    addTearDown(harness.close);

    final account = await harness.repository.authenticate(
      ' Wesley@Wiremit.Test ',
      'Wiremit-Demo-2026',
    );
    expect(account?.email, 'wesley@wiremit.test');
  });

  test(
    'auth accepts a retry after failed credentials and clears on sign-out',
    () async {
      const account = DemoAccount(
        name: 'Wesley Mambinge',
        email: 'wesley@wiremit.test',
      );
      final bloc = AuthBloc(
        (email, password) async =>
            email == account.email && password == 'test-verifier'
            ? account
            : null,
      );
      addTearDown(bloc.close);

      final failed = bloc.stream.firstWhere(
        (state) => state.issue == AuthIssue.invalidCredentials,
      );
      bloc.add(
        const AuthSignInRequested(
          email: 'wesley@wiremit.test',
          password: 'wrong',
        ),
      );
      expect((await failed).phase, AuthPhase.signedOut);

      final signedIn = bloc.stream.firstWhere(
        (state) => state.phase == AuthPhase.signedIn,
      );
      bloc.add(
        const AuthSignInRequested(
          email: 'wesley@wiremit.test',
          password: 'test-verifier',
        ),
      );
      expect((await signedIn).account, account);

      final signedOut = bloc.stream.firstWhere(
        (state) => state.phase == AuthPhase.signedOut,
      );
      bloc.add(const AuthSignOutRequested());
      expect((await signedOut).account, isNull);
    },
  );
}
