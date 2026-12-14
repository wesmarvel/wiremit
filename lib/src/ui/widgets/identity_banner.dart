import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';

class IdentityBanner extends StatelessWidget {
  const IdentityBanner({
    super.key,
    required this.status,
    required this.onPressed,
  });

  final IdentityStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (icon, title, subtitle) = switch (status) {
      IdentityStatus.notStarted => (
        Icons.verified_user_outlined,
        'Verify your identity',
        'Add a document and complete a selfie check.',
      ),
      IdentityStatus.inReview => (
        Icons.schedule_outlined,
        'Identity in review',
        'We’ve received your verification.',
      ),
      IdentityStatus.verified => (
        Icons.verified_outlined,
        'Identity verified',
        'Your verification is complete.',
      ),
    };
    final palette = context.wmColors;
    return WmSurface(
      onTap: onPressed,
      color: palette.successSurface,
      child: Row(
        children: [
          Icon(icon, color: palette.success, size: WmTokens.iconSize),
          const SizedBox(width: WmTokens.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.wmText.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.success,
                  ),
                ),
                Text(
                  subtitle,
                  style: context.wmText.bodySmall?.copyWith(
                    color: palette.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: WmTokens.sm),
          Icon(Icons.chevron_right_rounded, color: palette.success),
        ],
      ),
    );
  }
}
