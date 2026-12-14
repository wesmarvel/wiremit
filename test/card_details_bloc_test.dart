import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wiremit/wiremit.dart';

const _reveal = CardDetailsRevealRequested(
  card: PaymentCard(
    id: 'card-4417',
    name: 'Wiremit Visa',
    lastFour: '4417',
    expiryMonth: 8,
    expiryYear: 2029,
    walletEligible: true,
  ),
  cardholder: 'Wesley Mambinge',
);

void main() {
  test(
    'authenticates before revealing and masks the details after the timer',
    () async {
      final bloc = CardDetailsBloc(
        authenticate: () async => true,
        revealDuration: const Duration(milliseconds: 25),
      );
      addTearDown(bloc.close);
      final revealed = bloc.stream.firstWhere(
        (state) => state.phase == CardDetailsPhase.revealed,
      );
      final hidden = bloc.stream.firstWhere(
        (state) => state.phase == CardDetailsPhase.masked,
      );

      bloc.add(_reveal);

      expect((await revealed).details?.card.lastFour, '4417');
      expect((await hidden).details, isNull);
    },
  );

  test('hiding during authentication invalidates the pending result', () async {
    final auth = Completer<bool>();
    final bloc = CardDetailsBloc(authenticate: () => auth.future);
    addTearDown(bloc.close);
    final authenticating = bloc.stream.firstWhere(
      (state) => state.phase == CardDetailsPhase.authenticating,
    );
    bloc.add(_reveal);
    await authenticating;

    final hidden = bloc.stream.firstWhere(
      (state) => state.phase == CardDetailsPhase.masked,
    );
    bloc.add(const CardDetailsHidden());
    await hidden;
    auth.complete(true);
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.phase, CardDetailsPhase.masked);
    expect(bloc.state.details, isNull);
  });
}
