import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../../wiremit.dart';
import '../../constants/ui_labels.dart';
import '../../platform/capture_camera.dart';
import '../../widgets/camera_widgets.dart';

class IdentityLivenessScreen extends StatefulWidget {
  const IdentityLivenessScreen({
    super.key,
    required this.progress,
    required this.onStart,
  });

  final LivenessProgress? progress;
  final VoidCallback onStart;

  @override
  State<IdentityLivenessScreen> createState() => _IdentityLivenessScreenState();
}

class _IdentityLivenessScreenState extends State<IdentityLivenessScreen> {
  late final CaptureCamera _camera;
  late final IdentityBloc _identity;
  late final AppLifecycleListener _lifecycle;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    _camera = CaptureCamera();
    _identity = context.read<IdentityBloc>();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _holdTimer?.cancel();
        _identity.add(const IdentityPoseHoldChanged(holding: false));
      },
      onResume: _scheduleMockHold,
    );
    if (widget.progress != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _promptChanged();
      });
    }
  }

  @override
  void didUpdateWidget(covariant IdentityLivenessScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.progress?.currentPrompt != oldWidget.progress?.currentPrompt) {
      _promptChanged();
    }
  }

  void _promptChanged() {
    final prompt = widget.progress?.currentPrompt;
    if (prompt == null) return;
    if (MediaQuery.supportsAnnounceOf(context)) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          prompt.instruction,
          Directionality.of(context),
        ),
      );
    }
    _scheduleMockHold();
  }

  void _scheduleMockHold() {
    _holdTimer?.cancel();
    if (!mounted || widget.progress?.currentPrompt == null) return;
    final lead = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 1400)
        : const Duration(milliseconds: 850);
    _holdTimer = Timer(lead, () {
      if (mounted && !_identity.isClosed) {
        _identity.add(const IdentityPoseHoldChanged(holding: true));
      }
    });
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _lifecycle.dispose();
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    final prompt = progress?.currentPrompt;
    return ListenableBuilder(
      listenable: _camera,
      builder: (context, _) {
        final access = _camera.access;
        final ready = access == CameraAccess.ready;
        return WmPage(
          title: 'Selfie check',
          bottom: progress != null
              ? null
              : WmFlowFooter(
                  children: [
                    WmButton(
                      label: 'Start selfie check',
                      onPressed: access == CameraAccess.opening
                          ? null
                          : widget.onStart,
                    ),
                    if (!ready)
                      WmButton(
                        label: 'Use front camera',
                        kind: WmButtonKind.text,
                        onPressed: access == CameraAccess.opening
                            ? null
                            : () => requestIdentityCamera(
                                context,
                                _camera,
                                CameraLensDirection.front,
                              ),
                      ),
                  ],
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WmStepIndicator(
                step: 2,
                total: identityStepCount,
                label: 'Liveness',
              ),
              const SizedBox(height: WmTokens.xl),
              WmCameraFrame(
                shape: WmFrameShape.face,
                progress: progress?.holdProgress ?? 0,
                previewActive: ready,
                child: IdentityCameraPreview(
                  controller: _camera.controller,
                  icon: Icons.face_outlined,
                  label: ready
                      ? 'Front camera preview'
                      : access == CameraAccess.opening
                      ? 'Opening camera'
                      : 'Simulated preview',
                ),
              ),
              const SizedBox(height: WmTokens.xl),
              Semantics(
                header: true,
                liveRegion: !MediaQuery.supportsAnnounceOf(context),
                child: Text(
                  prompt?.instruction ?? 'Position your face in the oval',
                  textAlign: TextAlign.center,
                  style: context.wmText.headlineSmall,
                ),
              ),
              const SizedBox(height: WmTokens.sm),
              Text(
                prompt == null
                    ? 'Use even light and remove glasses or a hat. You can use the simulated preview for this demo.'
                    : 'Hold the pose until the ring fills.',
                textAlign: TextAlign.center,
                style: context.wmText.bodyMedium?.copyWith(
                  color: context.wmColors.secondaryInk,
                ),
              ),
              const SizedBox(height: WmTokens.lg),
              if (progress != null) ...[
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: WmTokens.sm,
                  runSpacing: WmTokens.sm,
                  children: [
                    for (final (index, step) in progress.prompts.indexed)
                      WmStatusChip(
                        label: index < progress.completed
                            ? '✓ ${step.label}'
                            : step.label,
                        tone: index < progress.completed
                            ? WmStatusTone.success
                            : index == progress.completed
                            ? WmStatusTone.warning
                            : WmStatusTone.neutral,
                      ),
                  ],
                ),
                const SizedBox(height: WmTokens.lg),
                Text(
                  '${(progress.timeRemaining.inMilliseconds / 1000).ceil()} seconds left',
                  textAlign: TextAlign.center,
                  style: context.wmText.bodySmall?.copyWith(
                    color: context.wmColors.secondaryInk,
                  ),
                ),
              ] else
                CameraAccessMessage(
                  access: access,
                  fallback: 'You can continue with a simulated preview.',
                ),
            ],
          ),
        );
      },
    );
  }
}
