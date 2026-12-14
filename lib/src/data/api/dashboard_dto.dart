import 'dart:math';

import '../../models/dashboard.dart';
import '../../models/money.dart';
import '../../models/wallet.dart';

final class DashboardDto {
  DashboardDto.fromJson(Map<String, Object?> json)
    : _customer = json['customer'] as Map<String, Object?>,
      _balance = json['balance'] as Map<String, Object?>,
      _card = json['card'] as Map<String, Object?>,
      _activity = json['activity'] as Map<String, Object?>;

  final Map<String, Object?> _customer;
  final Map<String, Object?> _balance;
  final Map<String, Object?> _card;
  final Map<String, Object?> _activity;

  Dashboard toDomain() {
    final currency = _balance['currency'] as String;
    final random = Random(_activity['seed'] as int);
    final newestAt = DateTime.parse(_activity['newestAt'] as String);
    final titles = (_activity['titles'] as List).cast<String>();
    final statuses = (_activity['statuses'] as List)
        .cast<String>()
        .map(ActivityStatus.values.byName)
        .toList(growable: false);

    return Dashboard(
      customer: Customer(
        id: _customer['id'] as String,
        name: _customer['name'] as String,
      ),
      balance: Money(
        minorUnits: _balance['minorUnits'] as int,
        currency: currency,
      ),
      card: PaymentCard(
        id: _card['id'] as String,
        name: _card['name'] as String,
        lastFour: _card['lastFour'] as String,
        expiryMonth: _card['expiryMonth'] as int,
        expiryYear: _card['expiryYear'] as int,
        walletEligible: _card['walletEligible'] as bool,
      ),
      activity: List.generate(
        _activity['count'] as int,
        (index) => ActivityItem(
          id: 'activity-$index',
          title: titles[random.nextInt(titles.length)],
          amount: Money(
            minorUnits: 100 + random.nextInt(50000),
            currency: currency,
          ),
          date: newestAt.subtract(Duration(minutes: index * 65)),
          status: statuses[random.nextInt(statuses.length)],
        ),
        growable: false,
      ),
    );
  }
}
