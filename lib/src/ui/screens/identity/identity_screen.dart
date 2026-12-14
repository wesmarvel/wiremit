import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../../wiremit.dart';
import 'document_screen.dart';
import 'liveness_screen.dart';
import 'review_screen.dart';

class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key});

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  late final IdentityBloc _identity;
  bool _selfieIntro = false;
  int _completedPrompts = 0;

  @override
  void initState() {
    super.initState();
    _identity = context.read<IdentityBloc>();
  }

  void _showSelfie() => setState(() => _selfieIntro = true);

  @override
  void dispose() {
    if (!_identity.isClosed &&
        _identity.state.phase != IdentityPhase.submitted) {
      _identity.add(const IdentityAbandoned());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<IdentityBloc, IdentityState>(
      listener: (context, state) {
        final completed = state.liveness?.completed ?? 0;
        if (completed > _completedPrompts) {
          unawaited(HapticFeedback.selectionClick());
        }
        _completedPrompts = completed;
        if (state.phase == IdentityPhase.liveness && _selfieIntro) {
          setState(() => _selfieIntro = false);
        }
      },
      builder: (context, state) {
        final progress = state.phase == IdentityPhase.liveness
            ? state.liveness
            : null;
        if (progress != null || (_selfieIntro && state.document != null)) {
          return IdentityLivenessScreen(
            progress: progress,
            onStart: () => _identity.add(const IdentityLivenessStarted()),
          );
        }
        return switch (state.phase) {
          IdentityPhase.document || IdentityPhase.savingDocument =>
            IdentityDocumentScreen(state: state, onContinue: _showSelfie),
          IdentityPhase.liveness => const SizedBox.shrink(),
          IdentityPhase.livenessFailed => _LivenessFailure(
            timedOut: state.issue == IdentityIssue.livenessTimedOut,
            onRetry: _showSelfie,
          ),
          IdentityPhase.review || IdentityPhase.submitting => PopScope(
            canPop: state.phase != IdentityPhase.submitting,
            child: IdentityReviewScreen(
              state: state,
              onRetakeSelfie: _showSelfie,
            ),
          ),
          IdentityPhase.submitted => _IdentitySubmitted(status: state.status),
        };
      },
    );
  }
}

class _LivenessFailure extends StatelessWidget {
  const _LivenessFailure({required this.timedOut, required this.onRetry});

  final bool timedOut;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => WmPage(
    title: 'Selfie check',
    bottom: WmFlowFooter(
      children: [
        WmButton(label: 'Try again', onPressed: onRetry),
        WmButton(
          label: 'Back to dashboard',
          kind: WmButtonKind.text,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: WmFeedback(
      icon: Icons.face_outlined,
      title: 'Liveness check failed',
      message: timedOut
          ? 'The check timed out. Keep your face inside the oval and hold each pose until the ring fills.'
          : 'Try with even lighting and keep your face inside the oval. Remove any glasses or hat.',
      emphasis: true,
    ),
  );
}

class _IdentitySubmitted extends StatelessWidget {
  const _IdentitySubmitted({required this.status});

  final IdentityStatus status;

  @override
  Widget build(BuildContext context) {
    final verified = status == IdentityStatus.verified;
    return WmPage(
      title: 'Verify identity',
      bottom: WmFlowFooter(
        children: [
          WmButton(
            label: 'Back to dashboard',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      child: WmFeedback(
        icon: Icons.verified_user_outlined,
        title: verified ? 'Identity verified' : 'Submitted',
        message: verified
            ? 'Your verification is complete. The document has been removed from this device.'
            : 'Your identity verification is in review. The document has been removed from this device.',
      ),
    );
  }
}
