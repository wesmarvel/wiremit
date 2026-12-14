import 'identity.dart';
import 'money.dart';
import 'wallet.dart';

final class Customer {
  const Customer({required this.id, required this.name});

  final String id;
  final String name;
}

enum ActivityStatus { pending, paid, failed, cancelled }

final class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.status,
  });

  final String id;
  final String title;
  final Money amount;
  final DateTime date;
  final ActivityStatus status;
}

final class Dashboard {
  Dashboard({
    required this.customer,
    required this.balance,
    required this.card,
    required List<ActivityItem> activity,
  }) : activity = List.unmodifiable(activity);

  final Customer customer;
  final Money balance;
  final PaymentCard card;
  final List<ActivityItem> activity;
}

enum ThemePreference { system, light, dark }

final class AppPreferences {
  const AppPreferences({
    this.balanceHidden = false,
    this.theme = ThemePreference.system,
  });

  final bool balanceHidden;
  final ThemePreference theme;
}

final class DashboardLocalState {
  const DashboardLocalState({
    required this.preferences,
    required this.identityStatus,
    this.walletMembership,
    this.cardControls = const CardControls(),
  });

  final AppPreferences preferences;
  final IdentityStatus identityStatus;
  final WalletMembership? walletMembership;
  final CardControls cardControls;
}
