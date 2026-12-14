enum WalletProvider { apple, google }

final class PaymentCard {
  const PaymentCard({
    required this.id,
    required this.name,
    required this.lastFour,
    required this.expiryMonth,
    required this.expiryYear,
    required this.walletEligible,
  });

  final String id;
  final String name;
  final String lastFour;
  final int expiryMonth;
  final int expiryYear;
  final bool walletEligible;

  String get maskedNumber => '•••• •••• •••• $lastFour';

  String get expiryLabel {
    final month = expiryMonth.toString().padLeft(2, '0');
    final year = (expiryYear % 100).toString().padLeft(2, '0');
    return '$month/$year';
  }
}

final class RevealedCardDetails {
  const RevealedCardDetails({required this.card, required this.cardholder});

  final PaymentCard card;
  final String cardholder;
}

final class WalletMembership {
  const WalletMembership({
    required this.cardId,
    required this.provider,
    required this.addedAt,
  });

  final String cardId;
  final WalletProvider provider;
  final DateTime addedAt;
}

enum CardControl { frozen, contactless, online }

final class CardControls {
  const CardControls({
    this.frozen = false,
    this.contactlessEnabled = true,
    this.onlineEnabled = true,
  });

  final bool frozen;
  final bool contactlessEnabled;
  final bool onlineEnabled;

  CardControls withChange(CardControl control, bool enabled) => CardControls(
    frozen: control == CardControl.frozen ? enabled : frozen,
    contactlessEnabled: control == CardControl.contactless
        ? enabled
        : contactlessEnabled,
    onlineEnabled: control == CardControl.online ? enabled : onlineEnabled,
  );
}
