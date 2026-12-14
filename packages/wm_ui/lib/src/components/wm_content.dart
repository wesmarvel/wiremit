import 'package:flutter/material.dart';

import '../constants/wm_tokens.dart';
import '../theme/wm_palette.dart';
import 'wm_layout.dart';

enum WmStatusTone { neutral, success, warning, error }

class WmStatusChip extends StatelessWidget {
  const WmStatusChip({
    super.key,
    required this.label,
    this.tone = WmStatusTone.neutral,
  });

  final String label;
  final WmStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    final (ink, background) = switch (tone) {
      WmStatusTone.neutral => (colors.secondaryInk, colors.softSurface),
      WmStatusTone.success => (colors.success, colors.successSurface),
      WmStatusTone.warning => (colors.warning, colors.warningSurface),
      WmStatusTone.error => (colors.error, colors.errorSurface),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(WmTokens.pillRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WmTokens.sm,
          vertical: WmTokens.xs,
        ),
        child: Text(
          label,
          style: context.wmText.labelMedium?.copyWith(color: ink),
        ),
      ),
    );
  }
}

class WmAmountDisplay extends StatelessWidget {
  const WmAmountDisplay({
    super.key,
    required this.amount,
    this.hidden = false,
    this.color,
    this.compact = false,
  });

  final String amount;
  final bool hidden;
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final type = compact
        ? context.wmText.titleMedium
        : context.wmText.displaySmall;
    return Semantics(
      label: hidden ? 'Balance hidden' : amount,
      excludeSemantics: true,
      child: Text(
        hidden ? '••••••' : amount,
        style: type?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: color,
        ),
      ),
    );
  }
}

class WmListRow extends StatelessWidget {
  const WmListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 22;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: context.wmText.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: context.wmText.bodySmall?.copyWith(
              color: context.wmColors.secondaryInk,
            ),
          ),
        if (largeText && trailing != null) ...[
          const SizedBox(height: WmTokens.sm),
          trailing!,
        ],
      ],
    );
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: WmTokens.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: WmTokens.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: WmTokens.md),
              ],
              Expanded(child: content),
              if (!largeText && trailing != null) ...[
                const SizedBox(width: WmTokens.sm),
                Flexible(flex: 0, child: trailing!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class WmCardTile extends StatelessWidget {
  const WmCardTile({
    super.key,
    required this.name,
    required this.lastFour,
    this.subtitle,
    this.status,
    this.onTap,
  });

  final String name;
  final String lastFour;
  final String? subtitle;
  final Widget? status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fitInline = MediaQuery.textScalerOf(context).scale(15) < 20;
    return WmSurface(
      onTap: onTap,
      child: Row(
        children: [
          const _CardThumbnail(),
          const SizedBox(width: WmTokens.md),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: context.wmText.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle ?? 'Ending $lastFour',
                  style: context.wmText.bodySmall?.copyWith(
                    color: context.wmColors.secondaryInk,
                  ),
                ),
                if (!fitInline && status != null) ...[
                  const SizedBox(height: WmTokens.sm),
                  status!,
                ],
              ],
            ),
          ),
          if (fitInline && status != null) ...[
            const SizedBox(width: WmTokens.sm),
            Flexible(flex: 0, child: status!),
          ],
        ],
      ),
    );
  }
}

class WmCardArtwork extends StatelessWidget {
  const WmCardArtwork({
    super.key,
    required this.number,
    this.cardholder,
    this.expiry,
  });

  final String number;
  final String? cardholder;
  final String? expiry;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(WmTokens.cardRadius),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [WmPalette.cardStart, WmPalette.cardEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: CustomPaint(
          painter: const WmCardLines(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 180),
            child: Padding(
              padding: const EdgeInsets.all(WmTokens.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.swap_horiz_rounded,
                        color: WmPalette.cardAccent,
                      ),
                      const SizedBox(width: WmTokens.xs),
                      Expanded(
                        child: Text(
                          'wiremit',
                          style: context.wmText.headlineSmall?.copyWith(
                            color: WmPalette.cardInk,
                          ),
                        ),
                      ),
                      Text(
                        'VISA',
                        style: context.wmText.labelLarge?.copyWith(
                          color: WmPalette.cardInk,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: WmTokens.xl),
                  const Icon(
                    Icons.contactless_outlined,
                    color: WmPalette.cardSecondaryInk,
                  ),
                  const SizedBox(height: WmTokens.sm),
                  Text(
                    number,
                    style: context.wmText.titleMedium?.copyWith(
                      color: WmPalette.cardInk,
                      letterSpacing: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (cardholder != null || expiry != null) ...[
                    const SizedBox(height: WmTokens.md),
                    Wrap(
                      spacing: WmTokens.xl,
                      runSpacing: WmTokens.xs,
                      children: [
                        if (cardholder != null)
                          Text(
                            cardholder!,
                            style: context.wmText.bodySmall?.copyWith(
                              color: WmPalette.cardSecondaryInk,
                            ),
                          ),
                        if (expiry != null)
                          Text(
                            'Expires $expiry',
                            style: context.wmText.bodySmall?.copyWith(
                              color: WmPalette.cardSecondaryInk,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardThumbnail extends StatelessWidget {
  const _CardThumbnail();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 56,
      height: 38,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [WmPalette.cardStart, WmPalette.cardEnd],
        ),
        borderRadius: BorderRadius.circular(WmTokens.fieldRadius),
      ),
      child: const Icon(
        Icons.credit_card_outlined,
        size: 22,
        color: WmPalette.cardAccent,
      ),
    ),
  );
}

class WmCardLines extends CustomPainter {
  const WmCardLines();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = WmPalette.cardAccent.withValues(alpha: .18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = WmTokens.iconStroke;
    for (var offset = 0.0; offset <= 48; offset += 12) {
      final path = Path()
        ..moveTo(size.width * .53 + offset, size.height + 8)
        ..quadraticBezierTo(
          size.width * .88 + offset,
          size.height * .65,
          size.width * .68 + offset,
          -8,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
