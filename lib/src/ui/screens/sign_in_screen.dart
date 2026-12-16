import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wm_ui/wm_ui.dart';

import '../../../wiremit.dart';
import '../constants/launch_intro_tokens.dart';
import 'launch_intro.dart';

/// Sign in, under a brand panel holding the 3D coin mark.
///
/// On a cold start the launch intro's coins fly into the mark here, and the
/// rest of the screen rises in as the intro clears.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.demo});

  /// Details of the demo account, shown under the form with a button that
  /// fills them in. Nothing is shown without them.
  final ({String email, String password})? demo;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen>
    with SingleTickerProviderStateMixin {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
      return;
    }
    // Wait while the launch intro covers the screen, then rise in as it clears.
    final stage = LaunchHandoff.maybeOf(context)?.stage ?? LaunchStage.landed;
    if (stage != LaunchStage.covering && _entrance.isDismissed) {
      _entrance.forward();
    }
  }

  void _fillDemo(({String email, String password}) demo) {
    _email.text = demo.email;
    _password.text = demo.password;
    // Clears any "Enter your…" messages left from an empty submit.
    _form.currentState!.validate();
  }

  void _submit() {
    final auth = context.read<AuthBloc>();
    if (auth.state.phase == AuthPhase.signingIn ||
        !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    TextInput.finishAutofillContext(shouldSave: false);
    auth.add(AuthSignInRequested(email: _email.text, password: _password.text));
  }

  @override
  void dispose() {
    _entrance.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    final insets = MediaQuery.paddingOf(context);
    // From the screen, not the viewport, so the panel keeps its size when the
    // keyboard opens.
    final screen = MediaQuery.sizeOf(context);
    final heroHeight = insets.top + (screen.height * 0.36).clamp(220.0, 320.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: colors.surface,
        body: SingleChildScrollView(
          child: Column(
            children: [
              _BrandPanel(
                height: heroHeight,
                topInset: insets.top,
                entrance: _entrance,
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      WmTokens.xl,
                      WmTokens.xl,
                      WmTokens.xl,
                      math.max(WmTokens.xl, insets.bottom),
                    ),
                    child: BlocBuilder<AuthBloc, AuthState>(builder: _formBody),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _formBody(BuildContext context, AuthState state) {
    final colors = context.wmColors;
    final busy = state.phase == AuthPhase.signingIn;
    final issue = switch (state.issue) {
      AuthIssue.invalidCredentials => 'Email or password is incorrect.',
      AuthIssue.unavailable => 'Couldn’t sign in. Please try again.',
      null => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Rise(
          animation: _entrance,
          at: 0.2,
          child: Semantics(
            header: true,
            child: Text(
              'Welcome to Wiremit',
              textAlign: TextAlign.center,
              style: context.wmText.headlineSmall?.copyWith(fontSize: 24),
            ),
          ),
        ),
        const SizedBox(height: WmTokens.sm),
        _Rise(
          animation: _entrance,
          at: 0.27,
          child: Text(
            'Sign in to continue.',
            textAlign: TextAlign.center,
            style: context.wmText.bodyMedium?.copyWith(
              color: colors.secondaryInk,
            ),
          ),
        ),
        const SizedBox(height: WmTokens.xl),
        AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Rise(
                  animation: _entrance,
                  at: 0.34,
                  child: TextFormField(
                    key: const ValueKey('sign-in-email'),
                    controller: _email,
                    enabled: !busy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.username],
                    decoration: _decoration(
                      context,
                      label: 'Email address',
                      icon: Icons.alternate_email_rounded,
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your email address.'
                        : null,
                  ),
                ),
                const SizedBox(height: WmTokens.lg),
                _Rise(
                  animation: _entrance,
                  at: 0.41,
                  child: TextFormField(
                    key: const ValueKey('sign-in-password'),
                    controller: _password,
                    enabled: !busy,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    autocorrect: false,
                    enableSuggestions: false,
                    onFieldSubmitted: (_) => _submit(),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter your password.'
                        : null,
                    decoration: _decoration(
                      context,
                      label: 'Password',
                      icon: Icons.lock_outline_rounded,
                      suffix: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 4),
                        child: IconButton(
                          tooltip: _obscure ? 'Show password' : 'Hide password',
                          onPressed: busy
                              ? null
                              : () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _Expanding(
                  child: issue == null
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: WmTokens.lg),
                          child: _Issue(message: issue),
                        ),
                ),
                const SizedBox(height: WmTokens.xl),
                _Rise(
                  animation: _entrance,
                  at: 0.48,
                  child: WmButton(
                    label: busy ? 'Signing in' : 'Sign in',
                    onPressed: _submit,
                    busy: busy,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.demo case final demo?) ...[
          const SizedBox(height: WmTokens.lg),
          _Rise(
            animation: _entrance,
            at: 0.55,
            child: _DemoAccount(
              email: demo.email,
              password: demo.password,
              onUse: busy ? null : () => _fillDemo(demo),
            ),
          ),
        ],
      ],
    );
  }

  /// Rounded, filled fields with the label inside, as in the brand panel's
  /// soft shapes. Focus draws a ring in the primary colour.
  InputDecoration _decoration(
    BuildContext context, {
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    final colors = context.wmColors;
    Color tone(Set<WidgetState> states) {
      if (states.contains(WidgetState.error)) return colors.error;
      if (states.contains(WidgetState.focused)) return colors.primary;
      return colors.secondaryInk;
    }

    return InputDecoration(
      labelText: label,
      prefixIcon: Padding(
        padding: const EdgeInsetsDirectional.only(start: 6),
        child: Icon(icon, size: 22),
      ),
      prefixIconColor: WidgetStateColor.resolveWith(tone),
      suffixIcon: suffix,
      suffixIconColor: colors.secondaryInk,
      filled: true,
      fillColor: colors.softSurface,
      contentPadding: const EdgeInsets.fromLTRB(
        WmTokens.lg,
        WmTokens.lg,
        WmTokens.lg,
        WmTokens.md,
      ),
      border: const _FieldBorder(),
      enabledBorder: const _FieldBorder(),
      disabledBorder: const _FieldBorder(),
      focusedBorder: _FieldBorder(
        side: BorderSide(color: colors.primary, width: 1.6),
      ),
      errorBorder: _FieldBorder(
        side: BorderSide(color: colors.error, width: 1.2),
      ),
      focusedErrorBorder: _FieldBorder(
        side: BorderSide(color: colors.error, width: 1.6),
      ),
    );
  }
}

/// The dark brand panel at the top: the coin mark, with soft rings and dots
/// around it, over a curved lower edge.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel({
    required this.height,
    required this.topInset,
    required this.entrance,
  });

  final double height;
  final double topInset;
  final Animation<double> entrance;

  static const _dip = 26.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, box) {
          final room = height - topInset - _dip;
          final side = math.min(room * 0.95, 300.0);
          final centre = Offset(box.maxWidth / 2, topInset + room * 0.54);
          return CustomPaint(
            painter: _PanelPainter(
              entrance: entrance,
              centre: centre,
              radius: WmCoinPainter.radiusFor(Size.square(side)),
              dip: _dip,
            ),
            child: Stack(
              children: [
                Positioned(
                  left: centre.dx - side / 2,
                  top: centre.dy - side / 2,
                  width: side,
                  height: side,
                  child: WiremitLaunchLogo(size: side),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PanelPainter extends CustomPainter {
  _PanelPainter({
    required this.entrance,
    required this.centre,
    required this.radius,
    required this.dip,
  }) : super(repaint: entrance);

  final Animation<double> entrance;
  final Offset centre;
  final double radius;
  final double dip;

  // Rings radiating from the mark, as money moving outward.
  static const _rings = [(1.85, 0.11), (2.55, 0.075), (3.4, 0.05), (4.4, 0.03)];

  // Dots around the mark: position and diameter in coin radii, then opacity.
  // Light ones are the lit green of the coin rims.
  static const _dots = [
    (-2.4, -1.0, 0.34, 0.5, false),
    (2.05, -1.55, 0.14, 0.8, true),
    (2.55, 0.8, 0.24, 0.38, false),
    (-1.85, 1.25, 0.1, 0.6, true),
    (3.55, -0.45, 0.08, 0.5, true),
    (-3.45, 0.25, 0.1, 0.35, false),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = entrance.value;
    final shape = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - dip)
      ..quadraticBezierTo(
        size.width / 2,
        size.height + dip,
        0,
        size.height - dip,
      )
      ..close();
    canvas.save();
    canvas.clipPath(shape);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            LaunchIntroTokens.backgroundLeft,
            LaunchIntroTokens.backgroundRight,
          ],
        ).createShader(Offset.zero & size),
    );

    // A soft green light falling from the upper right.
    final glow = Offset(size.width * 0.85, size.height * 0.05);
    final glowRadius = size.longestSide * 0.55;
    canvas.drawCircle(
      glow,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            WmPalette.brandGreen.withValues(alpha: 0.14),
            WmPalette.brandGreen.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glow, radius: glowRadius)),
    );

    for (final (index, (reach, alpha)) in _rings.indexed) {
      final grow = _phase(t, 0.05 + index * 0.07, 0.6);
      if (grow == 0) continue;
      canvas.drawCircle(
        centre,
        radius * reach * (0.7 + 0.3 * grow),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: alpha * grow),
      );
    }

    for (final (index, (x, y, diameter, alpha, light)) in _dots.indexed) {
      final pop = Curves.easeOutBack.transform(
        _phase(t, 0.15 + index * 0.05, 0.45),
      );
      if (pop <= 0) continue;
      final colour = light ? const Color(0xff8fe684) : WmPalette.brandGreen;
      canvas.drawCircle(
        centre + Offset(x, y) * radius,
        radius * diameter / 2 * pop,
        Paint()..color = colour.withValues(alpha: alpha * pop.clamp(0.0, 1.0)),
      );
    }
    canvas.restore();
  }

  /// Progress through the part of [t] from [start] lasting [length], 0 to 1.
  static double _phase(double t, double start, double length) =>
      Curves.easeOutCubic.transform(((t - start) / length).clamp(0.0, 1.0));

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.entrance != entrance ||
      old.centre != centre ||
      old.radius != radius ||
      old.dip != dip;
}

/// Fades [child] in and lifts it into place, over a part of [animation]
/// starting at [at].
class _Rise extends StatelessWidget {
  const _Rise({required this.animation, required this.at, required this.child});

  final Animation<double> animation;
  final double at;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rise = animation.drive(
      CurveTween(
        curve: Interval(at, math.min(1, at + 0.45), curve: Curves.easeOutCubic),
      ),
    );
    return FadeTransition(
      opacity: rise,
      child: AnimatedBuilder(
        animation: rise,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, 20 * (1 - rise.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }
}

/// Grows and shrinks with [child], or changes size at once when motion is
/// reduced: [AnimatedSize] cannot run with no duration.
class _Expanding extends StatelessWidget {
  const _Expanding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSize(
      duration: WmTokens.motion,
      curve: WmTokens.motionCurve,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

/// The demo account's details, with a button that fills them in.
class _DemoAccount extends StatelessWidget {
  const _DemoAccount({
    required this.email,
    required this.password,
    required this.onUse,
  });

  final String email;
  final String password;
  final VoidCallback? onUse;

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    final text = context.wmText;
    Widget detail(String label, String value) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label  ',
            style: TextStyle(color: colors.secondaryInk),
          ),
          TextSpan(
            text: value,
            style: TextStyle(color: colors.ink, fontWeight: FontWeight.w500),
          ),
        ],
      ),
      style: text.bodySmall,
    );

    return DecoratedBox(
      key: const ValueKey('sign-in-demo'),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.primary.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          WmTokens.lg,
          WmTokens.md,
          WmTokens.sm,
          WmTokens.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.key_rounded, size: 16, color: colors.primary),
                      const SizedBox(width: WmTokens.xs + 2),
                      Flexible(
                        child: Text('Demo account', style: text.titleSmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  detail('Email', email),
                  detail('Password', password),
                ],
              ),
            ),
            const SizedBox(width: WmTokens.xs),
            TextButton(
              onPressed: onUse,
              child: const Text('Fill in'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Issue extends StatelessWidget {
  const _Issue({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.wmColors;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.errorSurface,
          borderRadius: BorderRadius.circular(WmTokens.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: WmTokens.md,
            vertical: WmTokens.md,
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: colors.error, size: 20),
              const SizedBox(width: WmTokens.sm + 2),
              Expanded(
                child: Text(
                  message,
                  style: context.wmText.bodySmall?.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded field border that keeps the label inside the fill, like a filled
/// field, but draws a full ring when it has a side.
class _FieldBorder extends InputBorder {
  const _FieldBorder({BorderSide side = BorderSide.none})
    : super(borderSide: side);

  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  bool get isOutline => false;

  @override
  _FieldBorder copyWith({BorderSide? borderSide}) =>
      _FieldBorder(side: borderSide ?? this.borderSide);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  _FieldBorder scale(double t) => _FieldBorder(side: borderSide.scale(t));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_radius.toRRect(rect).deflate(borderSide.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(_radius.toRRect(rect));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is _FieldBorder
      ? _FieldBorder(side: BorderSide.lerp(a.borderSide, borderSide, t))
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is _FieldBorder
      ? _FieldBorder(side: BorderSide.lerp(borderSide, b.borderSide, t))
      : super.lerpTo(b, t);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none || borderSide.width == 0) return;
    canvas.drawRRect(
      _radius.toRRect(rect).deflate(borderSide.width / 2),
      borderSide.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _FieldBorder && other.borderSide == borderSide;

  @override
  int get hashCode => borderSide.hashCode;
}
