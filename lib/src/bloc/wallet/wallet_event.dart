part of 'wallet_bloc.dart';

sealed class WalletEvent {
  const WalletEvent();
}

final class WalletStarted extends WalletEvent {
  const WalletStarted({required this.card, required this.provider});

  final PaymentCard card;
  final WalletProvider provider;
}

final class WalletTermsChanged extends WalletEvent {
  const WalletTermsChanged({required this.accepted});

  final bool accepted;
}

final class WalletCodeSubmitted extends WalletEvent {
  const WalletCodeSubmitted(this.code);

  final String code;
}

final class WalletCodeResendRequested extends WalletEvent {
  const WalletCodeResendRequested();
}

final class WalletCancelled extends WalletEvent {
  const WalletCancelled();
}

final class _WalletResendTick extends WalletEvent {
  const _WalletResendTick(this.generation);

  final int generation;
}
