part of 'card_details_bloc.dart';

sealed class CardDetailsEvent {
  const CardDetailsEvent();
}

final class CardDetailsRevealRequested extends CardDetailsEvent {
  const CardDetailsRevealRequested({
    required this.card,
    required this.cardholder,
  });

  final PaymentCard card;
  final String cardholder;
}

final class CardDetailsHidden extends CardDetailsEvent {
  const CardDetailsHidden();
}
