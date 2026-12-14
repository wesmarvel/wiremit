import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wm_ui/wm_ui.dart';

import '../platform/capture_camera.dart';

Future<void> requestIdentityCamera(
  BuildContext context,
  CaptureCamera camera,
  CameraLensDirection direction,
) async {
  var granted = false;
  try {
    granted = await Permission.camera.isGranted;
  } catch (_) {
    // The camera controller provides the fallback state if a plugin is unavailable.
  }
  if (!context.mounted) return;
  if (!granted) {
    final document = direction == CameraLensDirection.back;
    final proceed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: WmContent(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WmSectionHeading(
                title: document
                    ? 'Capture your document'
                    : 'Start a selfie check',
              ),
              const SizedBox(height: WmTokens.md),
              Text(
                document
                    ? 'Allow camera access to photograph your document. The photo is encrypted on this device.'
                    : 'Allow camera access to see yourself while following the selfie prompts.',
              ),
              const SizedBox(height: WmTokens.xl),
              WmButton(
                label: 'Continue to camera',
                onPressed: () => Navigator.pop(context, true),
              ),
              WmButton(
                label: 'Not now',
                kind: WmButtonKind.text,
                onPressed: () => Navigator.pop(context, false),
              ),
            ],
          ),
        ),
      ),
    );
    if (proceed != true || !context.mounted) return;
  }
  await camera.open(direction);
}

class IdentityCameraPreview extends StatelessWidget {
  const IdentityCameraPreview({
    super.key,
    required this.controller,
    required this.icon,
    required this.label,
  });

  final CameraController? controller;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final camera = controller;
    final size = camera?.value.previewSize;
    if (camera == null || size == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(WmTokens.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: context.wmColors.primary, size: 32),
              const SizedBox(height: WmTokens.sm),
              Text(
                label,
                textAlign: TextAlign.center,
                style: context.wmText.bodySmall?.copyWith(
                  color: context.wmColors.secondaryInk,
                ),
              ),
            ],
          ),
        ),
      );
    }
    final portrait = MediaQuery.orientationOf(context) == Orientation.portrait;
    return Semantics(
      label: label,
      child: SizedBox.expand(
        child: ClipRect(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: portrait ? size.shortestSide : size.longestSide,
              height: portrait ? size.longestSide : size.shortestSide,
              child: CameraPreview(camera),
            ),
          ),
        ),
      ),
    );
  }
}

class CameraAccessMessage extends StatelessWidget {
  const CameraAccessMessage({
    super.key,
    required this.access,
    required this.fallback,
  });

  final CameraAccess access;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final message = switch (access) {
      CameraAccess.denied => 'Camera access was declined. $fallback',
      CameraAccess.blocked => 'Allow camera access in Settings. $fallback',
      CameraAccess.unavailable => 'A camera is unavailable. $fallback',
      _ => null,
    };
    if (message == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: WmTokens.md),
        Semantics(
          liveRegion: true,
          child: Text(message, style: context.wmText.bodySmall),
        ),
        if (access == CameraAccess.blocked)
          WmButton(
            label: 'Open Settings',
            kind: WmButtonKind.text,
            onPressed: () => unawaited(openAppSettings()),
          ),
      ],
    );
  }
}
