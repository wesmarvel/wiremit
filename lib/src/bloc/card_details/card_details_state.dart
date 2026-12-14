part of 'card_details_bloc.dart';

enum CardDetailsPhase { masked, authenticating, revealed, denied }

final class CardDetailsState {
  const CardDetailsState({this.phase = CardDetailsPhase.masked, this.details});

  final CardDetailsPhase phase;
  final RevealedCardDetails? details;
}
