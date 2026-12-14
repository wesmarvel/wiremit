import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/wm_tokens.dart';
import '../theme/wm_palette.dart';

enum WmFrameShape { document, face }

class WmCameraFrame extends StatelessWidget {
  const WmCameraFrame({
    super.key,
    required this.shape,
    required this.child,
    this.progress = 0,
    this.previewActive = false,
  });

  final WmFrameShape shape;
  final Widget child;
  final double progress;
  final bool previewActive;

  @override
  Widget build(BuildContext context) {
    final face = shape == WmFrameShape.face;
    final palette = context.wmColors;
    final frame = ColoredBox(
      color: palette.softSurface,
      child: CustomPaint(
        foregroundPainter: _FramePainter(
          shape: shape,
          progress: progress.clamp(0, 1),
          line: previewActive ? WmPalette.cardInk : palette.outline,
          highlight: previewActive ? WmPalette.cardAccent : palette.primary,
        ),
        child: Center(child: child),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: face ? 230 : 440),
        child: AspectRatio(
          aspectRatio: face ? 4 / 5 : 4 / 3,
          child: face
              ? ClipOval(child: frame)
              : ClipRRect(
                  borderRadius: BorderRadius.circular(WmTokens.cardRadius),
                  child: frame,
                ),
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  const _FramePainter({
    required this.shape,
    required this.progress,
    required this.line,
    required this.highlight,
  });

  final WmFrameShape shape;
  final double progress;
  final Color line;
  final Color highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = WmTokens.iconStroke;
    if (shape == WmFrameShape.face) {
      final oval = (Offset.zero & size).deflate(4);
      canvas.drawOval(oval, paint..strokeWidth = 3);
      if (progress > 0) {
        canvas.drawArc(
          oval,
          -math.pi / 2,
          2 * math.pi * progress,
          false,
          paint..color = highlight,
        );
      }
      return;
    }

    const inset = WmTokens.md;
    const length = WmTokens.xl;
    final right = size.width - inset;
    final bottom = size.height - inset;
    final corners = Path()
      ..moveTo(inset, inset + length)
      ..lineTo(inset, inset)
      ..lineTo(inset + length, inset)
      ..moveTo(right - length, inset)
      ..lineTo(right, inset)
      ..lineTo(right, inset + length)
      ..moveTo(right, bottom - length)
      ..lineTo(right, bottom)
      ..lineTo(right - length, bottom)
      ..moveTo(inset + length, bottom)
      ..lineTo(inset, bottom)
      ..lineTo(inset, bottom - length);
    canvas.drawPath(corners, paint);
  }

  @override
  bool shouldRepaint(covariant _FramePainter oldDelegate) =>
      shape != oldDelegate.shape ||
      progress != oldDelegate.progress ||
      line != oldDelegate.line ||
      highlight != oldDelegate.highlight;
}
