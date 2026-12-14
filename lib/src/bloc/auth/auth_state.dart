part of 'auth_bloc.dart';

enum AuthPhase { signedOut, signingIn, signedIn }

enum AuthIssue { invalidCredentials, unavailable }

final class AuthState {
  const AuthState({this.phase = AuthPhase.signedOut, this.account, this.issue});

  final AuthPhase phase;
  final DemoAccount? account;
  final AuthIssue? issue;
}
