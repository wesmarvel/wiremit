import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../data/wiremit_repository.dart';
import '../../models/validators.dart';
import '../../models/wallet.dart';

part 'wallet_event.dart';
part 'wallet_state.dart';

final class WalletBloc extends Bloc<WalletEvent, WalletState> {
  WalletBloc(
    WiremitRepository repository, {
    Duration resendDelay = const Duration(seconds: 60),
  }) : _repository = repository,
       _resendDelay = resendDelay,
       super(const WalletState()) {
    on<WalletEvent>(
      _onEvent,
      transformer: (events, handle) => events.asyncExpand(handle),
    );
  }

  static const maxWrongAttempts = 3;

  final WiremitRepository _repository;
  final Duration _resendDelay;
  final _resendClock = Stopwatch();
  Timer? _resendTimer;
  int _resendGeneration = 0;

  Future<void> _onEvent(WalletEvent event, Emitter<WalletState> emit) async {
    switch (event) {
      case WalletStarted(:final card, :final provider):
        await _start(card, provider, emit);
      case WalletTermsChanged(:final accepted):
        if (state.phase == WalletPhase.confirmation) {
          emit(state._update(termsAccepted: accepted));
        }
      case WalletCodeSubmitted(:final code):
        await _submitCode(code, emit);
      case WalletCodeResendRequested():
        await _resendCode(emit);
      case WalletCancelled():
        _stopResendTimer();
        emit(const WalletState());
      case _WalletResendTick(:final generation):
        if (generation != _resendGeneration ||
            state.phase != WalletPhase.confirmation) {
          return;
        }
        final remaining = _remaining;
        if (remaining == Duration.zero) _stopResendTimer();
        emit(state._update(resendAfter: remaining, issue: state.issue));
    }
  }

  Future<void> _start(
    PaymentCard card,
    WalletProvider provider,
    Emitter<WalletState> emit,
  ) async {
    _stopResendTimer();
    emit(
      WalletState(
        phase: WalletPhase.sendingCode,
        card: card,
        provider: provider,
      ),
    );
    try {
      final existing = _repository.walletMembership(card.id);
      if (existing != null) {
        emit(
          state._update(phase: WalletPhase.alreadyAdded, membership: existing),
        );
        return;
      }
      await _repository.sendWalletCode(card, provider);
      _startResendTimer();
      emit(
        state._update(phase: WalletPhase.confirmation, resendAfter: _remaining),
      );
    } on WalletRequestRejected {
      _fail(WalletIssue.ineligible, emit);
    } catch (_) {
      _fail(WalletIssue.unavailable, emit);
    }
  }

  Future<void> _submitCode(String code, Emitter<WalletState> emit) async {
    if (state.phase != WalletPhase.confirmation) return;
    if (!state.termsAccepted) {
      emit(state._update(issue: WalletIssue.termsRequired));
      return;
    }
    if (!isWalletCode(code)) {
      emit(state._update(issue: WalletIssue.invalidCode));
      return;
    }

    emit(state._update(phase: WalletPhase.adding));
    try {
      final membership = await _repository.provisionWallet(
        state.card!,
        state.provider!,
        code,
      );
      _stopResendTimer();
      emit(
        state._update(
          phase: membership.provider == state.provider
              ? WalletPhase.added
              : WalletPhase.alreadyAdded,
          resendAfter: Duration.zero,
          membership: membership,
        ),
      );
    } on WalletRequestRejected catch (rejection) {
      if (rejection.reason == WalletRejection.ineligible) {
        _fail(WalletIssue.ineligible, emit);
        return;
      }

      final attempts = state.failedAttempts + 1;
      if (attempts >= maxWrongAttempts) {
        _stopResendTimer();
        emit(
          state._update(
            phase: WalletPhase.failed,
            failedAttempts: attempts,
            resendAfter: Duration.zero,
            issue: WalletIssue.attemptLimit,
          ),
        );
      } else {
        emit(
          state._update(
            phase: WalletPhase.confirmation,
            failedAttempts: attempts,
            resendAfter: _remaining,
            issue: WalletIssue.wrongCode,
          ),
        );
      }
    } catch (_) {
      emit(
        state._update(
          phase: WalletPhase.confirmation,
          resendAfter: _remaining,
          issue: WalletIssue.unavailable,
        ),
      );
    }
  }

  Future<void> _resendCode(Emitter<WalletState> emit) async {
    if (state.phase != WalletPhase.confirmation || _remaining > Duration.zero) {
      return;
    }
    emit(state._update(phase: WalletPhase.sendingCode));
    try {
      await _repository.sendWalletCode(state.card!, state.provider!);
      _startResendTimer();
      emit(
        state._update(phase: WalletPhase.confirmation, resendAfter: _remaining),
      );
    } on WalletRequestRejected {
      _fail(WalletIssue.ineligible, emit);
    } catch (_) {
      emit(
        state._update(
          phase: WalletPhase.confirmation,
          resendAfter: Duration.zero,
          issue: WalletIssue.unavailable,
        ),
      );
    }
  }

  Duration get _remaining {
    if (_resendTimer == null) return Duration.zero;
    final remaining = _resendDelay - _resendClock.elapsed;
    return remaining.isNegative ? Duration.zero : remaining;
  }

  void _startResendTimer() {
    _stopResendTimer();
    if (isClosed || _resendDelay <= Duration.zero) return;
    _resendClock.start();
    final generation = _resendGeneration;
    const oneSecond = Duration(seconds: 1);
    final interval = _resendDelay < oneSecond ? _resendDelay : oneSecond;
    _resendTimer = Timer.periodic(interval, (_) {
      if (!isClosed) add(_WalletResendTick(generation));
    });
  }

  void _stopResendTimer() {
    _resendGeneration++;
    _resendTimer?.cancel();
    _resendTimer = null;
    _resendClock
      ..stop()
      ..reset();
  }

  void _fail(WalletIssue issue, Emitter<WalletState> emit) {
    _stopResendTimer();
    emit(
      state._update(
        phase: WalletPhase.failed,
        resendAfter: Duration.zero,
        issue: issue,
      ),
    );
  }

  @override
  Future<void> close() {
    _stopResendTimer();
    return super.close();
  }
}
