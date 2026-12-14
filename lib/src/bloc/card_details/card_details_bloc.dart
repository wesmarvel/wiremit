import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../models/wallet.dart';

part 'card_details_event.dart';
part 'card_details_state.dart';

final class CardDetailsBloc extends Bloc<CardDetailsEvent, CardDetailsState> {
  CardDetailsBloc({
    required Future<bool> Function() authenticate,
    Duration revealDuration = const Duration(seconds: 30),
  }) : _authenticate = authenticate,
       _revealDuration = revealDuration,
       super(const CardDetailsState()) {
    on<CardDetailsRevealRequested>(_reveal);
    on<CardDetailsHidden>(_hide);
  }

  final Future<bool> Function() _authenticate;
  final Duration _revealDuration;
  Timer? _hideTimer;
  int _revealGeneration = 0;

  Future<void> _reveal(
    CardDetailsRevealRequested event,
    Emitter<CardDetailsState> emit,
  ) async {
    if (state.phase == CardDetailsPhase.authenticating ||
        state.phase == CardDetailsPhase.revealed) {
      return;
    }

    final generation = ++_revealGeneration;
    emit(const CardDetailsState(phase: CardDetailsPhase.authenticating));
    var authenticated = false;
    try {
      authenticated = await _authenticate();
    } catch (_) {}
    if (emit.isDone || generation != _revealGeneration) return;

    if (!authenticated) {
      emit(const CardDetailsState(phase: CardDetailsPhase.denied));
      return;
    }

    emit(
      CardDetailsState(
        phase: CardDetailsPhase.revealed,
        details: RevealedCardDetails(
          card: event.card,
          cardholder: event.cardholder,
        ),
      ),
    );
    _hideTimer = Timer(_revealDuration, () {
      if (!isClosed && generation == _revealGeneration) {
        add(const CardDetailsHidden());
      }
    });
  }

  void _hide(CardDetailsHidden event, Emitter<CardDetailsState> emit) {
    _revealGeneration++;
    _hideTimer?.cancel();
    _hideTimer = null;
    emit(const CardDetailsState());
  }

  @override
  Future<void> close() {
    _revealGeneration++;
    _hideTimer?.cancel();
    return super.close();
  }
}
