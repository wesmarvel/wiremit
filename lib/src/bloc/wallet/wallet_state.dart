part of 'wallet_bloc.dart';

enum WalletPhase {
  idle,
  sendingCode,
  confirmation,
  adding,
  added,
  alreadyAdded,
  failed,
}

enum WalletIssue {
  ineligible,
  invalidCode,
  wrongCode,
  attemptLimit,
  termsRequired,
  unavailable,
}

final class WalletState {
  const WalletState({
    this.phase = WalletPhase.idle,
    this.card,
    this.provider,
    this.termsAccepted = false,
    this.failedAttempts = 0,
    this.resendAfter = Duration.zero,
    this.issue,
    this.membership,
  });

  final WalletPhase phase;
  final PaymentCard? card;
  final WalletProvider? provider;
  final bool termsAccepted;
  final int failedAttempts;
  final Duration resendAfter;
  final WalletIssue? issue;
  final WalletMembership? membership;

  bool get canResend =>
      phase == WalletPhase.confirmation && resendAfter == Duration.zero;

  WalletState _update({
    WalletPhase? phase,
    bool? termsAccepted,
    int? failedAttempts,
    Duration? resendAfter,
    WalletIssue? issue,
    WalletMembership? membership,
  }) {
    return WalletState(
      phase: phase ?? this.phase,
      card: card,
      provider: provider,
      termsAccepted: termsAccepted ?? this.termsAccepted,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      resendAfter: resendAfter ?? this.resendAfter,
      issue: issue,
      membership: membership ?? this.membership,
    );
  }
}
