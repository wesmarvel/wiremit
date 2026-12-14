part of 'dashboard_bloc.dart';

sealed class DashboardEvent {
  const DashboardEvent();
}

/// Use for the initial load, pull to refresh, and retry.
final class DashboardRequested extends DashboardEvent {
  const DashboardRequested();
}

final class DashboardBalanceVisibilityChanged extends DashboardEvent {
  const DashboardBalanceVisibilityChanged({required this.hidden});

  final bool hidden;
}

final class DashboardThemeChanged extends DashboardEvent {
  const DashboardThemeChanged(this.theme);

  final ThemePreference theme;
}

final class DashboardCardControlChanged extends DashboardEvent {
  const DashboardCardControlChanged(this.control, {required this.enabled});

  final CardControl control;
  final bool enabled;
}

final class _DashboardLocalStateChanged extends DashboardEvent {
  const _DashboardLocalStateChanged();
}
