import '../../models/demo_account.dart';

abstract final class DemoAccountSeed {
  static const account = DemoAccount(
    name: 'Rudo Moyo',
    email: 'rudo@wiremit.test',
  );

  /// Shown on the sign-in screen so anyone trying the demo can sign in.
  /// SQLite keeps only the [verifier] derived from it.
  static const password = 'Wiremit-Demo-2026';

  static const salt = '6a80f21fa8fe7b393aa486fdb5faff62';
  static const verifier =
      '1535283349af26d2749fde2adc2faeeecca9bba2e3564a31da4e7931db539a6d';
  static const iterations = 150000;
}
