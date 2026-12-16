import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';
import 'package:wiremit/src/data/local/demo_account_seed.dart';
import 'package:wiremit/src/data/local/wiremit_database.dart';
import 'package:wiremit/wiremit.dart';

import 'support/ui_harness.dart';

void main() {
  setUpAll(useHostSqlite);

  test('SQLite seeds Rudo as the sole demo account', () async {
    final harness = UiHarness();
    addTearDown(harness.close);

    final credential = harness.database.demoCredential();
    expect(credential.account.name, 'Rudo Moyo');
    expect(credential.account.email, 'rudo@wiremit.test');
    expect(
      await harness.repository.authenticate('someone@wiremit.test', 'wrong'),
      isNull,
    );
    expect(
      await harness.repository.authenticate(credential.account.email, 'wrong'),
      isNull,
    );
  });

  test('the demo password signs in to the seeded account', () async {
    final harness = UiHarness();
    addTearDown(harness.close);

    expect(DemoAccountSeed.password, 'Wiremit-Demo-2026');
    final account = await harness.repository.authenticate(
      ' Rudo@Wiremit.Test ',
      DemoAccountSeed.password,
    );
    expect(account?.email, 'rudo@wiremit.test');
  });

  test('an install seeded with the earlier test user moves to Rudo', () {
    final directory = Directory.systemTemp.createTempSync('wiremit-test-');
    final dbPath = path.join(directory.path, 'wiremit.sqlite3');
    addTearDown(() => directory.deleteSync(recursive: true));
    WiremitDatabase.open(dbPath).close();

    final old = sqlite3.open(dbPath);
    old.execute(
      "UPDATE demo_account SET name = 'Wesley Mambinge', "
      "email = 'wesley@wiremit.test' WHERE id = 1",
    );
    old.userVersion = 3;
    old.dispose();

    final upgraded = WiremitDatabase.open(dbPath);
    try {
      final credential = upgraded.demoCredential();
      expect(credential.account.name, 'Rudo Moyo');
      expect(credential.account.email, 'rudo@wiremit.test');
      expect(credential.verifier, DemoAccountSeed.verifier);
    } finally {
      upgraded.close();
    }
    final reopened = sqlite3.open(dbPath);
    expect(reopened.userVersion, 4);
    reopened.dispose();
  });

  test(
    'auth accepts a retry after failed credentials and clears on sign-out',
    () async {
      const account = DemoAccount(
        name: 'Rudo Moyo',
        email: 'rudo@wiremit.test',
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
          email: 'rudo@wiremit.test',
          password: 'wrong',
        ),
      );
      expect((await failed).phase, AuthPhase.signedOut);

      final signedIn = bloc.stream.firstWhere(
        (state) => state.phase == AuthPhase.signedIn,
      );
      bloc.add(
        const AuthSignInRequested(
          email: 'rudo@wiremit.test',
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
