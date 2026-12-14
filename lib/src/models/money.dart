final class Money {
  const Money({required this.minorUnits, required this.currency});

  final int minorUnits;
  final String currency;
}

String formatMoney(Money money) {
  final whole = (money.minorUnits ~/ 100).abs().toString();
  final fraction = money.minorUnits
      .remainder(100)
      .abs()
      .toString()
      .padLeft(2, '0');
  final grouped = StringBuffer();
  for (var index = 0; index < whole.length; index++) {
    if (index > 0 && (whole.length - index) % 3 == 0) grouped.write(',');
    grouped.write(whole[index]);
  }
  final sign = money.minorUnits < 0 ? '-' : '';
  return '$sign${money.currency} $grouped.$fraction';
}
