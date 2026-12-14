part of 'identity_bloc.dart';

sealed class IdentityEvent {
  const IdentityEvent();
}

final class IdentityDocumentTypeSelected extends IdentityEvent {
  const IdentityDocumentTypeSelected(this.type);

  final DocumentType type;
}

final class IdentityDocumentCaptured extends IdentityEvent {
  IdentityDocumentCaptured({
    required this.fileName,
    required Uint8List bytes,
    required this.source,
  }) : _bytes = Uint8List.fromList(bytes);

  final String fileName;
  final Uint8List _bytes;
  final DocumentSource source;
}

final class IdentityDocumentRetakeRequested extends IdentityEvent {
  const IdentityDocumentRetakeRequested();
}

final class IdentityLivenessStarted extends IdentityEvent {
  const IdentityLivenessStarted();
}

/// The capture adapter signals when the customer starts or stops holding a pose.
final class IdentityPoseHoldChanged extends IdentityEvent {
  const IdentityPoseHoldChanged({required this.holding});

  final bool holding;
}

final class IdentityConsentChanged extends IdentityEvent {
  const IdentityConsentChanged({required this.given});

  final bool given;
}

final class IdentitySubmissionRequested extends IdentityEvent {
  const IdentitySubmissionRequested();
}

final class IdentityAbandoned extends IdentityEvent {
  const IdentityAbandoned();
}

final class _IdentityLivenessTick extends IdentityEvent {
  const _IdentityLivenessTick(this.generation);

  final int generation;
}
