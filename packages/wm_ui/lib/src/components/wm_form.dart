import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/wm_tokens.dart';
import '../theme/wm_palette.dart';

class WmSegment<T> {
  const WmSegment(this.value, this.label);

  final T value;
  final String label;
}

class WmSegmentedControl<T> extends StatelessWidget {
  const WmSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<WmSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    final largeText = MediaQuery.textScalerOf(context).scale(15) >= 22;
    final choices = segments
        .map((segment) {
          final checked = selected == segment.value;
          final radius = BorderRadius.circular(WmTokens.pillRadius);
          return Semantics(
            selected: checked,
            button: true,
            child: Material(
              color: checked ? colors.primary : Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: () => onChanged(segment.value),
                borderRadius: radius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: WmTokens.touchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WmTokens.md,
                      vertical: WmTokens.sm,
                    ),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        segment.label,
                        textAlign: TextAlign.center,
                        style: context.wmText.labelMedium?.copyWith(
                          color: checked ? colors.onPrimary : colors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        })
        .toList(growable: false);
    return Container(
      padding: const EdgeInsets.all(WmTokens.xs),
      decoration: BoxDecoration(
        color: colors.softSurface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(
          largeText ? WmTokens.cardRadius : WmTokens.pillRadius,
        ),
      ),
      child: largeText
          ? Wrap(
              spacing: WmTokens.xs,
              runSpacing: WmTokens.xs,
              children: choices,
            )
          : Row(
              children: [for (final choice in choices) Expanded(child: choice)],
            ),
    );
  }
}

class WmCodeInput extends StatefulWidget {
  const WmCodeInput({
    super.key,
    required this.controller,
    this.label = 'Verification code',
    this.onChanged,
    this.onSubmitted,
    this.error,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? error;
  final bool enabled;

  @override
  State<WmCodeInput> createState() => _WmCodeInputState();
}

class _WmCodeInputState extends State<WmCodeInput> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    final controller = widget.controller;
    final height = MediaQuery.textScalerOf(context).scale(24) + WmTokens.lg;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: context.wmText.labelLarge),
        const SizedBox(height: WmTokens.sm),
        Stack(
          children: [
            ExcludeSemantics(
              child: ListenableBuilder(
                listenable: Listenable.merge([controller, _focus]),
                builder: (context, child) {
                  final code = controller.text;
                  return Row(
                    children: [
                      for (var index = 0; index < 6; index++) ...[
                        if (index > 0) const SizedBox(width: WmTokens.sm),
                        Expanded(
                          child: AnimatedContainer(
                            duration: WmTokens.motionOf(context),
                            curve: WmTokens.motionCurve,
                            height: height < WmTokens.buttonHeight
                                ? WmTokens.buttonHeight
                                : height,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: widget.enabled
                                  ? colors.surface
                                  : colors.softSurface,
                              borderRadius: BorderRadius.circular(
                                WmTokens.fieldRadius,
                              ),
                              border: Border.all(
                                color: widget.error != null
                                    ? colors.error
                                    : _focus.hasFocus && index == code.length
                                    ? colors.primary
                                    : colors.outline,
                                width: _focus.hasFocus && index == code.length
                                    ? 2
                                    : 1,
                              ),
                            ),
                            child: Text(
                              index < code.length ? code[index] : '',
                              style: context.wmText.titleMedium,
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            Positioned.fill(
              child: Semantics(
                label: 'Six-digit ${widget.label.toLowerCase()}',
                child: TextField(
                  controller: controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: const TextStyle(color: Colors.transparent),
                  cursorColor: Colors.transparent,
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                ),
              ),
            ),
          ],
        ),
        if (widget.error != null) ...[
          const SizedBox(height: WmTokens.sm),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.error!,
              style: context.wmText.bodySmall?.copyWith(color: colors.error),
            ),
          ),
        ],
      ],
    );
  }
}

class WmStepIndicator extends StatelessWidget {
  const WmStepIndicator({
    super.key,
    required this.step,
    required this.total,
    required this.label,
  });

  final int step;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Step $step of $total. $label',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var index = 0; index < total; index++) ...[
              if (index > 0) const SizedBox(width: WmTokens.xs),
              Expanded(
                child: AnimatedContainer(
                  duration: WmTokens.motionOf(context),
                  curve: WmTokens.motionCurve,
                  height: WmTokens.xs,
                  decoration: BoxDecoration(
                    color: index < step
                        ? context.wmColors.primary
                        : context.wmColors.border,
                    borderRadius: BorderRadius.circular(WmTokens.pillRadius),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: WmTokens.sm),
        Text(
          'Step $step of $total · $label',
          style: context.wmText.bodySmall?.copyWith(
            color: context.wmColors.secondaryInk,
          ),
        ),
      ],
    ),
  );
}
