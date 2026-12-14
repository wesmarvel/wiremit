part of 'identity_bloc.dart';

enum IdentityPhase {
  document,
  savingDocument,
  liveness,
  livenessFailed,
  review,
  submitting,
  submitted,
}

enum IdentityIssue {
  chooseDocumentType,
  invalidDocument,
  storageFailed,
  livenessTimedOut,
  livenessCheckFailed,
  consentRequired,
  submissionFailed,
}

final class IdentityState {
  const IdentityState({
    this.phase = IdentityPhase.document,
    this.documentType,
    this.document,
    this.liveness,
    this.consentGiven = false,
    this.status = IdentityStatus.notStarted,
    this.issue,
    this.documentProblem,
  });

  final IdentityPhase phase;
  final DocumentType? documentType;
  final IdentityDocument? document;
  final LivenessProgress? liveness;
  final bool consentGiven;
  final IdentityStatus status;
  final IdentityIssue? issue;
  final DocumentProblem? documentProblem;

  IdentityState _update({
    IdentityPhase? phase,
    LivenessProgress? liveness,
    bool? consentGiven,
    IdentityIssue? issue,
    DocumentProblem? documentProblem,
  }) {
    return IdentityState(
      phase: phase ?? this.phase,
      documentType: documentType,
      document: document,
      liveness: liveness ?? this.liveness,
      consentGiven: consentGiven ?? this.consentGiven,
      status: status,
      issue: issue,
      documentProblem: documentProblem,
    );
  }
}
