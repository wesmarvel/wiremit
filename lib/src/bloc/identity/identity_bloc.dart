import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:bloc/bloc.dart';

import '../../data/wiremit_repository.dart';
import '../../models/identity.dart';
import '../../models/validators.dart';

part 'identity_event.dart';
part 'identity_state.dart';

final class IdentityBloc extends Bloc<IdentityEvent, IdentityState> {
  IdentityBloc(
    WiremitRepository repository, {
    Duration holdDuration = const Duration(seconds: 1),
    Duration checkTimeout = const Duration(seconds: 8),
    Duration tickInterval = const Duration(milliseconds: 100),
    Random? random,
  }) : assert(holdDuration > Duration.zero),
       assert(checkTimeout > Duration.zero),
       assert(tickInterval > Duration.zero),
       _repository = repository,
       _holdDuration = holdDuration,
       _checkTimeout = checkTimeout,
       _tickInterval = tickInterval,
       _random = random ?? Random(),
       super(_entryState(repository.identityStatus)) {
    on<IdentityEvent>(
      _onEvent,
      transformer: (events, handle) => events.asyncExpand(handle),
    );
  }

  final WiremitRepository _repository;
  final Duration _holdDuration;
  final Duration _checkTimeout;
  final Duration _tickInterval;
  final Random _random;
  final _promptClock = Stopwatch();
  final _holdClock = Stopwatch();
  Timer? _livenessTimer;
  int _livenessGeneration = 0;

  static IdentityState _entryState(IdentityStatus status) {
    return IdentityState(
      phase: status == IdentityStatus.notStarted
          ? IdentityPhase.document
          : IdentityPhase.submitted,
      status: status,
    );
  }

  Future<void> _onEvent(
    IdentityEvent event,
    Emitter<IdentityState> emit,
  ) async {
    switch (event) {
      case IdentityDocumentTypeSelected(:final type):
        if (state.phase == IdentityPhase.document &&
            state.documentType != type) {
          _discardDocument(type, emit);
        }
      case IdentityDocumentCaptured():
        await _saveDocument(event, emit);
      case IdentityDocumentRetakeRequested():
        if (state.phase != IdentityPhase.submitted) {
          _discardDocument(state.documentType, emit);
        }
      case IdentityLivenessStarted():
        _startLiveness(emit);
      case IdentityPoseHoldChanged(:final holding):
        if (state.phase != IdentityPhase.liveness) return;
        if (holding) {
          _holdClock.start();
        } else {
          _holdClock
            ..stop()
            ..reset();
        }
      case _IdentityLivenessTick(:final generation):
        if (generation == _livenessGeneration &&
            state.phase == IdentityPhase.liveness) {
          await _tick(emit);
        }
      case IdentityConsentChanged(:final given):
        if (state.phase == IdentityPhase.review) {
          emit(state._update(consentGiven: given));
        }
      case IdentitySubmissionRequested():
        await _submit(emit);
      case IdentityAbandoned():
        _discardDocument(null, emit);
    }
  }

  Future<void> _saveDocument(
    IdentityDocumentCaptured event,
    Emitter<IdentityState> emit,
  ) async {
    if (state.phase != IdentityPhase.document) return;
    final type = state.documentType;
    if (type == null) {
      emit(state._update(issue: IdentityIssue.chooseDocumentType));
      return;
    }

    emit(state._update(phase: IdentityPhase.savingDocument));
    try {
      final document = await _repository.saveIdentityDocument(
        type: type,
        source: event.source,
        fileName: event.fileName,
        bytes: event._bytes,
      );
      emit(IdentityState(documentType: type, document: document));
    } on InvalidDocument catch (error) {
      emit(
        state._update(
          phase: IdentityPhase.document,
          issue: IdentityIssue.invalidDocument,
          documentProblem: error.problem,
        ),
      );
    } catch (_) {
      emit(
        state._update(
          phase: IdentityPhase.document,
          issue: IdentityIssue.storageFailed,
        ),
      );
    }
  }

  void _discardDocument(DocumentType? nextType, Emitter<IdentityState> emit) {
    try {
      _repository.discardIdentityDocument();
      _stopLiveness();
      final status = _repository.identityStatus;
      emit(
        status == IdentityStatus.notStarted
            ? IdentityState(documentType: nextType)
            : _entryState(status),
      );
    } catch (_) {
      emit(state._update(issue: IdentityIssue.storageFailed));
    }
  }

  void _startLiveness(Emitter<IdentityState> emit) {
    final phase = state.phase;
    if (state.document == null ||
        (phase != IdentityPhase.document &&
            phase != IdentityPhase.livenessFailed &&
            phase != IdentityPhase.review)) {
      return;
    }
    _stopLiveness();
    final prompts = List<LivenessPrompt>.of(LivenessPrompt.values)
      ..shuffle(_random);
    _beginPrompt();
    emit(
      state._update(
        phase: IdentityPhase.liveness,
        consentGiven: false,
        liveness: LivenessProgress(
          prompts: prompts,
          completed: 0,
          holdProgress: 0,
          timeRemaining: _checkTimeout,
        ),
      ),
    );
    _scheduleTick();
  }

  Future<void> _tick(Emitter<IdentityState> emit) async {
    final progress = state.liveness!;
    final remaining = _checkTimeout - _promptClock.elapsed;
    if (remaining <= Duration.zero) {
      _failLiveness(IdentityIssue.livenessTimedOut, emit);
      return;
    }

    final heldFor = _holdClock.elapsed;
    emit(
      state._update(
        liveness: LivenessProgress(
          prompts: progress.prompts,
          completed: progress.completed,
          holdProgress: min(
            1.0,
            heldFor.inMicroseconds / _holdDuration.inMicroseconds,
          ),
          timeRemaining: remaining,
        ),
      ),
    );
    if (heldFor < _holdDuration) {
      _scheduleTick();
      return;
    }

    try {
      final passed = await _repository
          .checkLiveness(progress.currentPrompt!)
          .timeout(remaining);
      if (!passed) {
        _failLiveness(IdentityIssue.livenessCheckFailed, emit);
        return;
      }
    } on TimeoutException {
      _failLiveness(IdentityIssue.livenessTimedOut, emit);
      return;
    } catch (_) {
      _failLiveness(IdentityIssue.livenessCheckFailed, emit);
      return;
    }

    final completed = progress.completed + 1;
    final finished = completed == progress.prompts.length;
    emit(
      state._update(
        phase: finished ? IdentityPhase.review : IdentityPhase.liveness,
        liveness: LivenessProgress(
          prompts: progress.prompts,
          completed: completed,
          holdProgress: finished ? 1 : 0,
          timeRemaining: finished ? Duration.zero : _checkTimeout,
        ),
      ),
    );
    if (finished) {
      _stopLiveness();
    } else {
      _beginPrompt();
      _scheduleTick();
    }
  }

  void _beginPrompt() {
    _promptClock
      ..reset()
      ..start();
    _holdClock
      ..stop()
      ..reset();
  }

  void _scheduleTick() {
    if (isClosed) return;
    final generation = _livenessGeneration;
    _livenessTimer = Timer(_tickInterval, () {
      if (!isClosed) add(_IdentityLivenessTick(generation));
    });
  }

  void _stopLiveness() {
    _livenessGeneration++;
    _livenessTimer?.cancel();
    _livenessTimer = null;
    _promptClock.stop();
    _holdClock.stop();
  }

  void _failLiveness(IdentityIssue issue, Emitter<IdentityState> emit) {
    _stopLiveness();
    emit(state._update(phase: IdentityPhase.livenessFailed, issue: issue));
  }

  Future<void> _submit(Emitter<IdentityState> emit) async {
    if (state.phase != IdentityPhase.review) return;
    if (!state.consentGiven) {
      emit(state._update(issue: IdentityIssue.consentRequired));
      return;
    }

    emit(state._update(phase: IdentityPhase.submitting));
    try {
      final status = await _repository.submitIdentity(state.liveness!.prompts);
      emit(_entryState(status));
    } catch (_) {
      emit(
        state._update(
          phase: IdentityPhase.review,
          issue: IdentityIssue.submissionFailed,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _stopLiveness();
    await super.close();
    _repository.discardIdentityDocument();
  }
}
