import 'dart:async';

import 'package:bloc/bloc.dart';

import '../../data/wiremit_repository.dart';
import '../../models/dashboard.dart';
import '../../models/wallet.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

final class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc(WiremitRepository repository)
    : _repository = repository,
      super(DashboardState(local: repository.dashboardState(null))) {
    on<DashboardEvent>(
      _onEvent,
      transformer: (events, handle) => events.asyncExpand(handle),
    );
    _localChanges = _repository.dashboardChanges.listen((_) {
      if (!isClosed) add(const _DashboardLocalStateChanged());
    });
  }

  final WiremitRepository _repository;
  late final StreamSubscription<void> _localChanges;

  Future<void> _onEvent(
    DashboardEvent event,
    Emitter<DashboardState> emit,
  ) async {
    switch (event) {
      case DashboardRequested():
        await _load(emit);
      case DashboardBalanceVisibilityChanged(:final hidden):
        _savePreference(() => _repository.setBalanceHidden(hidden), emit);
      case DashboardThemeChanged(:final theme):
        _savePreference(() => _repository.setTheme(theme), emit);
      case DashboardCardControlChanged(:final control, :final enabled):
        final card = state.dashboard?.card;
        if (card != null) {
          _savePreference(
            () => _repository.setCardControl(card.id, control, enabled),
            emit,
          );
        }
      case _DashboardLocalStateChanged():
        _syncLocalState(emit);
    }
  }

  Future<void> _load(Emitter<DashboardState> emit) async {
    final current = state.dashboard;
    emit(
      DashboardState(
        phase: current == null
            ? DashboardPhase.loading
            : DashboardPhase.refreshing,
        dashboard: current,
        local: state.local,
      ),
    );
    try {
      final dashboard = await _repository.fetchDashboard();
      emit(
        DashboardState(
          phase: DashboardPhase.ready,
          dashboard: dashboard,
          local: _repository.dashboardState(dashboard.card.id),
        ),
      );
    } catch (_) {
      emit(
        DashboardState(
          phase: DashboardPhase.failure,
          dashboard: current,
          local: state.local,
          issue: DashboardIssue.loadFailed,
        ),
      );
    }
  }

  void _savePreference(void Function() save, Emitter<DashboardState> emit) {
    try {
      save();
    } on Exception {
      emit(
        DashboardState(
          phase: state.phase,
          dashboard: state.dashboard,
          local: state.local,
          issue: DashboardIssue.preferencesFailed,
        ),
      );
    }
  }

  void _syncLocalState(Emitter<DashboardState> emit) {
    emit(
      DashboardState(
        phase: state.phase,
        dashboard: state.dashboard,
        local: _repository.dashboardState(state.dashboard?.card.id),
        issue: state.issue == DashboardIssue.loadFailed ? state.issue : null,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _localChanges.cancel();
    await super.close();
  }
}
