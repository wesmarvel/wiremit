import 'package:bloc/bloc.dart';

import '../../models/demo_account.dart';

part 'auth_event.dart';
part 'auth_state.dart';

final class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc(this._authenticate) : super(const AuthState()) {
    on<AuthEvent>(
      _onEvent,
      transformer: (events, handle) => events.asyncExpand(handle),
    );
  }

  final Future<DemoAccount?> Function(String email, String password)
  _authenticate;

  Future<void> _onEvent(AuthEvent event, Emitter<AuthState> emit) async {
    switch (event) {
      case AuthSignInRequested(:final email, :final password):
        if (state.phase != AuthPhase.signedOut) return;
        emit(const AuthState(phase: AuthPhase.signingIn));
        try {
          final account = await _authenticate(email, password);
          emit(
            account == null
                ? const AuthState(issue: AuthIssue.invalidCredentials)
                : AuthState(phase: AuthPhase.signedIn, account: account),
          );
        } catch (_) {
          emit(const AuthState(issue: AuthIssue.unavailable));
        }
      case AuthSignOutRequested():
        emit(const AuthState());
    }
  }
}
