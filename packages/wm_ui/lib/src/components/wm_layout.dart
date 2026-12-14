import 'package:flutter/material.dart';

import '../constants/wm_tokens.dart';
import '../theme/wm_palette.dart';

class WmPage extends StatelessWidget {
  const WmPage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.bottom,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(24);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: scaled >= 36 ? scaled * 2 + WmTokens.lg : 60,
        title: Text(title, maxLines: 2),
        actions: actions,
      ),
      body: SafeArea(top: false, child: WmContent(child: child)),
      bottomNavigationBar: bottom,
    );
  }
}

class WmContent extends StatelessWidget {
  const WmContent({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(WmTokens.gutter),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: WmTokens.maxContentWidth),
        child: SingleChildScrollView(
          padding: padding,
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

class WmSurface extends StatelessWidget {
  const WmSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(WmTokens.lg),
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? context.wmColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.wmColors.border),
        borderRadius: BorderRadius.circular(WmTokens.cardRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class WmSectionHeading extends StatelessWidget {
  const WmSectionHeading({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: context.wmText.titleMedium),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: WmTokens.sm),
          Flexible(
            child: Align(alignment: Alignment.centerRight, child: action!),
          ),
        ],
      ],
    );
  }
}

class WmFeedback extends StatelessWidget {
  const WmFeedback({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.emphasis = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final palette = context.wmColors;
    return WmSurface(
      padding: const EdgeInsets.symmetric(
        horizontal: WmTokens.lg,
        vertical: WmTokens.xl,
      ),
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: emphasis ? palette.errorSurface : palette.successSurface,
            ),
            child: Padding(
              padding: const EdgeInsets.all(WmTokens.lg),
              child: Icon(
                icon,
                color: emphasis ? palette.error : palette.success,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: WmTokens.lg),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: context.wmText.headlineSmall,
            ),
          ),
          const SizedBox(height: WmTokens.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.wmText.bodyMedium?.copyWith(
              color: palette.secondaryInk,
            ),
          ),
          if (action != null) ...[const SizedBox(height: WmTokens.xl), action!],
        ],
      ),
    );
  }
}

class WmSkeleton extends StatelessWidget {
  const WmSkeleton({
    super.key,
    required this.height,
    this.width = double.infinity,
  });

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.wmColors.softSurface,
        borderRadius: BorderRadius.circular(WmTokens.cardRadius),
      ),
    ),
  );
}

class WmFlowFooter extends StatelessWidget {
  const WmFlowFooter({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(
      WmTokens.gutter,
      WmTokens.sm,
      WmTokens.gutter,
      WmTokens.md,
    ),
    child: Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: WmTokens.maxContentWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
