import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../../wiremit.dart';
import '../../constants/ui_labels.dart';
import '../../widgets/document_preview.dart';

class IdentityReviewScreen extends StatelessWidget {
  const IdentityReviewScreen({
    super.key,
    required this.state,
    required this.onRetakeSelfie,
  });

  final IdentityState state;
  final VoidCallback onRetakeSelfie;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<IdentityBloc>();
    final document = state.document!;
    final busy = state.phase == IdentityPhase.submitting;
    final issue = switch (state.issue) {
      IdentityIssue.storageFailed => 'Couldn’t clear the document. Try again.',
      IdentityIssue.submissionFailed =>
        'Couldn’t submit your verification. Try again.',
      IdentityIssue.consentRequired => 'Confirm your consent to submit.',
      _ => null,
    };

    return WmPage(
      title: 'Check your photos',
      bottom: WmFlowFooter(
        children: [
          WmButton(
            label: busy ? 'Submitting' : 'Submit',
            busy: busy,
            onPressed: state.consentGiven
                ? () => bloc.add(const IdentitySubmissionRequested())
                : null,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const WmStepIndicator(
            step: 3,
            total: identityStepCount,
            label: 'Review',
          ),
          const SizedBox(height: WmTokens.lg),
          WmSurface(
            padding: const EdgeInsets.symmetric(horizontal: WmTokens.md),
            child: WmListRow(
              title: document.type.captureName,
              subtitle: '${document.format.name.toUpperCase()} document ready',
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(WmTokens.fieldRadius),
                child: ColoredBox(
                  color: context.wmColors.softSurface,
                  child: SizedBox(
                    width: 48,
                    height: 42,
                    child: DocumentPreview(
                      key: ObjectKey(document),
                      document: document,
                      thumbnail: true,
                    ),
                  ),
                ),
              ),
              trailing: WmButton(
                label: 'Retake',
                kind: WmButtonKind.text,
                onPressed: busy
                    ? null
                    : () => bloc.add(const IdentityDocumentRetakeRequested()),
              ),
            ),
          ),
          const SizedBox(height: WmTokens.md),
          WmSurface(
            padding: const EdgeInsets.symmetric(horizontal: WmTokens.md),
            child: WmListRow(
              title: 'Selfie check',
              subtitle: 'Liveness passed',
              leading: CircleAvatar(
                radius: 22,
                backgroundColor: context.wmColors.successSurface,
                foregroundColor: context.wmColors.success,
                child: const Icon(Icons.face_outlined),
              ),
              trailing: WmButton(
                label: 'Retake',
                kind: WmButtonKind.text,
                onPressed: busy ? null : onRetakeSelfie,
              ),
            ),
          ),
          const SizedBox(height: WmTokens.lg),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text(
              'I confirm the document belongs to me and consent to the identity check.',
            ),
            value: state.consentGiven,
            onChanged: busy
                ? null
                : (value) =>
                      bloc.add(IdentityConsentChanged(given: value ?? false)),
          ),
          const SizedBox(height: WmTokens.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline,
                size: 20,
                color: context.wmColors.primary,
              ),
              const SizedBox(width: WmTokens.sm),
              Expanded(
                child: Text(
                  'Your document is encrypted on this device and removed after submission or when you exit the flow.',
                  style: context.wmText.bodySmall?.copyWith(
                    color: context.wmColors.secondaryInk,
                  ),
                ),
              ),
            ],
          ),
          if (issue != null) ...[
            const SizedBox(height: WmTokens.lg),
            Semantics(
              liveRegion: true,
              child: Text(
                issue,
                style: context.wmText.bodyMedium?.copyWith(
                  color: context.wmColors.error,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
