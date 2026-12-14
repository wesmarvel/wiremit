part of 'dashboard_bloc.dart';

enum DashboardPhase { initial, loading, refreshing, ready, failure }

enum DashboardIssue { loadFailed, preferencesFailed }

final class DashboardState {
  const DashboardState({
    this.phase = DashboardPhase.initial,
    this.dashboard,
    required this.local,
    this.issue,
  });

  final DashboardPhase phase;
  final Dashboard? dashboard;
  final DashboardLocalState local;
  final DashboardIssue? issue;
}
