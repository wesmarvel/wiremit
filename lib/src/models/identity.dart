enum IdentityStatus { notStarted, inReview, verified }

enum DocumentType { passport, nationalId, driversLicence }

enum DocumentFormat { jpg, png, pdf }

enum DocumentSource { camera, upload }

final class IdentityDocument {
  const IdentityDocument({
    required this.type,
    required this.format,
    required this.source,
  });

  final DocumentType type;
  final DocumentFormat format;
  final DocumentSource source;
}

enum LivenessPrompt { lookStraight, blink, turnLeft, turnRight, smile }

final class LivenessProgress {
  LivenessProgress({
    required List<LivenessPrompt> prompts,
    required this.completed,
    required this.holdProgress,
    required this.timeRemaining,
  }) : prompts = List.unmodifiable(prompts);

  final List<LivenessPrompt> prompts;
  final int completed;
  final double holdProgress;
  final Duration timeRemaining;

  LivenessPrompt? get currentPrompt =>
      completed < prompts.length ? prompts[completed] : null;
}
