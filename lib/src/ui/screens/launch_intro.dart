import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:wm_ui/wm_ui.dart';

import '../constants/launch_intro_tokens.dart';

/// How far the launch intro has got, as the screens beneath it see it.
enum LaunchStage {
  /// The intro covers the screen. Entrances wait.
  covering,

  /// The intro is clearing: its coins are flying into [WiremitLaunchLogo], or
  /// it is fading. Entrances play now.
  revealing,

  /// The intro has gone.
  landed,
}

/// What the launch intro tells the screens beneath it, and where it finds the
/// logo it lands on.
final class LaunchHandoff extends ChangeNotifier {
  LaunchHandoff._(this._stage);

  LaunchStage _stage;
  LaunchStage get stage => _stage;

  GlobalKey? _target;

  void _advance(LaunchStage stage) {
    if (stage.index <= _stage.index) return;
    _stage = stage;
    notifyListeners();
  }

  /// The handoff of the launch intro above [context], if there is one. The
  /// context rebuilds as the stage changes.
  static LaunchHandoff? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_HandoffScope>()?.notifier;
}

class _HandoffScope extends InheritedNotifier<LaunchHandoff> {
  const _HandoffScope({required LaunchHandoff handoff, required super.child})
    : super(notifier: handoff);
}

/// Opens the app with the Wiremit mark, rendered live in 3D.
///
/// The two coins are tossed in, then circle each other while the app beneath
/// opens. Once [ready] is true they close into the logo at their next rest and
/// the wordmark joins them. Then, if the screen beneath shows a
/// [WiremitLaunchLogo], the coins fly into it while the intro clears, and that
/// logo takes over in the same place and pose. Otherwise the intro fades.
///
/// The intro cannot be skipped, but it is bounded: if the app is still opening
/// after [LaunchIntroTokens.maximumWait], it gives way to the app's own
/// loading state. It does not play at all when the system asks for reduced
/// motion.
class WiremitLaunchIntro extends StatefulWidget {
  const WiremitLaunchIntro({super.key, required this.child, this.ready = true});

  final Widget child;

  /// Whether the app beneath has finished opening, successfully or not.
  final bool ready;

  @override
  State<WiremitLaunchIntro> createState() => _WiremitLaunchIntroState();
}

class _WiremitLaunchIntroState extends State<WiremitLaunchIntro>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _handoff = LaunchHandoff._(LaunchStage.covering);
  final _stage = GlobalKey();
  final _pose = ValueNotifier(WmCoinPose.arrival(0));
  final _frame = ValueNotifier(const _Frame());
  double? _lockupStart;
  WmCoinPose? _lockupFrom;
  double? _landingStart;
  Timer? _fade;
  bool _visible = true;
  bool _fading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ??
        WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations;
    if (reducedMotion && _visible) {
      _ticker.stop();
      _fade?.cancel();
      _visible = false;
      _handoff._advance(LaunchStage.landed);
    } else if (_visible && !_ticker.isActive) {
      _ticker.start();
    }
  }

  void _tick(Duration elapsed) {
    final now = _seconds(elapsed);

    if (_landingStart case final start?) {
      final progress = ((now - start) / _seconds(LaunchIntroTokens.landing))
          .clamp(0.0, 1.0);
      _pose.value = WmCoinPose.lerp(
        WmCoinPose.mark,
        WmCoinPose.still,
        Curves.easeInOutCubic.transform(progress),
      );
      _frame.value = _frame.value.copyWith(landing: progress);
      if (progress >= 1) _finish();
      return;
    }

    if (_lockupStart case final start?) {
      final progress = ((now - start) / _seconds(LaunchIntroTokens.lockup))
          .clamp(0.0, 1.0);
      _frame.value = _frame.value.copyWith(lockup: progress);
      _pose.value = WmCoinPose.lerp(
        _lockupFrom!,
        WmCoinPose.mark,
        Curves.easeInOutCubic.transform(progress),
      );
      final held =
          start +
          _seconds(LaunchIntroTokens.lockup) +
          _seconds(LaunchIntroTokens.hold);
      if (now >= held) _leave(now);
      return;
    }

    final arrival = _seconds(LaunchIntroTokens.arrival);
    if (now < arrival) {
      _pose.value = WmCoinPose.arrival(now / arrival);
      return;
    }
    // The coins circle each other at least once, then close into the logo at
    // the first rest after the app is ready.
    final loop = now - arrival;
    final pose = WmCoinPose.exchange(loop);
    _pose.value = pose;
    if (widget.ready &&
        loop >= _seconds(WmCoinPose.turn) &&
        WmCoinPose.restingAt(loop)) {
      _lockupStart = now;
      _lockupFrom = pose;
    } else if (!widget.ready &&
        now >= _seconds(LaunchIntroTokens.maximumWait)) {
      _leave(now);
    }
  }

  /// Clears the intro: into the logo beneath if the logo has formed and there
  /// is one to land on, otherwise by fading.
  void _leave(double now) {
    if (!mounted || _landingStart != null || _fading) return;
    final target = _lockupStart == null ? null : _targetRect();
    setState(() {
      if (target != null) {
        _landingStart = now;
        _frame.value = _frame.value.copyWith(target: target);
      } else {
        _fading = true;
        _fade = Timer(LaunchIntroTokens.exit, _finish);
      }
    });
    _handoff._advance(LaunchStage.revealing);
  }

  /// Where the logo beneath sits on the intro, if it is laid out on screen.
  Rect? _targetRect() {
    final target = _handoff._target?.currentContext?.findRenderObject();
    final stage = _stage.currentContext?.findRenderObject();
    if (target is! RenderBox || stage is! RenderBox) return null;
    if (!target.attached || !target.hasSize || !stage.hasSize) return null;
    final rect =
        stage.globalToLocal(target.localToGlobal(Offset.zero)) & target.size;
    return (Offset.zero & stage.size).overlaps(rect) ? rect : null;
  }

  void _finish() {
    if (!_visible) return;
    _ticker.stop();
    _fade?.cancel();
    _handoff._advance(LaunchStage.landed);
    if (mounted) setState(() => _visible = false);
  }

  @override
  void dispose() {
    _fade?.cancel();
    _ticker.dispose();
    _handoff.dispose();
    _pose.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _HandoffScope(
      handoff: _handoff,
      child: Stack(
        key: _stage,
        alignment: Alignment.center,
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            excluding: _visible,
            child: ExcludeFocus(
              excluding: _visible,
              child: AbsorbPointer(
                absorbing: _visible,
                // Nothing beneath the opaque intro needs to animate until it
                // starts to clear and the app shows through.
                child: TickerMode(
                  enabled: _handoff.stage != LaunchStage.covering,
                  child: widget.child,
                ),
              ),
            ),
          ),
          if (_visible)
            AnimatedOpacity(
              key: const ValueKey('launch-intro'),
              opacity: _fading ? 0 : 1,
              duration: LaunchIntroTokens.exit,
              curve: Curves.easeOut,
              child: AnimatedScale(
                scale: _fading ? 1.04 : 1,
                duration: LaunchIntroTokens.exit,
                curve: Curves.easeOut,
                child: _IntroStage(pose: _pose, frame: _frame),
              ),
            ),
        ],
      ),
    );
  }
}

/// Where the intro is in its lockup and landing, and where it is landing.
@immutable
final class _Frame {
  const _Frame({this.lockup = 0, this.landing = 0, this.target});

  /// Progress through the lockup, from 0 to 1.
  final double lockup;

  /// Progress through the landing, from 0 to 1.
  final double landing;

  /// The logo the coins land on, in the intro's coordinates.
  final Rect? target;

  _Frame copyWith({double? lockup, double? landing, Rect? target}) => _Frame(
    lockup: lockup ?? this.lockup,
    landing: landing ?? this.landing,
    target: target ?? this.target,
  );
}

class _IntroStage extends StatelessWidget {
  const _IntroStage({required this.pose, required this.frame});

  final ValueNotifier<WmCoinPose> pose;
  final ValueNotifier<_Frame> frame;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Theme(
          data: WmTheme.dark,
          child: Material(
            type: MaterialType.transparency,
            child: Semantics(
              label: 'Wiremit. Smart money solutions.',
              image: true,
              excludeSemantics: true,
              child: LayoutBuilder(
                builder: (context, bounds) => ListenableBuilder(
                  listenable: frame,
                  builder: (context, _) => _layout(bounds.biggest, frame.value),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The backdrop, the coins and the wordmark for one frame.
  ///
  /// While the coins circle they are drawn large and centred. Through the
  /// lockup they shrink if the full logo would not otherwise fit the width,
  /// and slide left so that mark and wordmark together end up centred. The
  /// wordmark slides out from behind the mark's edge as it goes, clipped there,
  /// and never reaches past where it finally rests.
  ///
  /// When landing, the coins fly from the logo to the target and shrink to its
  /// size, while the wordmark and the backdrop fade to the screen beneath.
  Widget _layout(Size screen, _Frame frame) {
    final travel = Curves.easeInOutCubic.transform(frame.lockup);
    final reach = WmCoinPainter.markReach;
    final logoWidth =
        reach.left +
        reach.right +
        LaunchIntroTokens.wordmarkGap +
        LaunchIntroTokens.wordmarkWidth;

    final circling = screen.shortestSide * 0.14;
    final locked = math.min(circling, screen.width * 0.84 / logoWidth);
    final lockRadius = circling + (locked - circling) * travel;
    final shift = (logoWidth / 2 - reach.left) * lockRadius * travel;
    final lockCentre = Offset(screen.width / 2 - shift, screen.height / 2);
    final edge = lockCentre.dx + reach.right * lockRadius;
    final wordsWidth = LaunchIntroTokens.wordmarkWidth * lockRadius;
    final wordsLeft =
        edge +
        LaunchIntroTokens.wordmarkGap * lockRadius -
        (1 - travel) * wordsWidth;

    var centre = lockCentre;
    var radius = lockRadius;
    var backdrop = 1.0;
    var words = math.min(1.0, travel * 2);
    if (frame.target case final target?) {
      final flight = Curves.easeInOutCubic.transform(frame.landing);
      centre = Offset.lerp(lockCentre, target.center, flight)!;
      radius += (WmCoinPainter.radiusFor(target.size) - radius) * flight;
      backdrop =
          1 -
          Curves.easeInOut.transform(
            ((frame.landing - 0.1) / 0.8).clamp(0.0, 1.0),
          );
      words *= 1 - Curves.easeOut.transform(math.min(frame.landing / 0.35, 1));
    }
    final side = radius * 5;

    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: backdrop,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    LaunchIntroTokens.backgroundLeft,
                    LaunchIntroTokens.backgroundRight,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          key: const ValueKey('launch-intro-coins'),
          left: centre.dx - side / 2,
          top: centre.dy - side / 2,
          width: side,
          height: side,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: WmCoinPainter(pose: pose, onDark: true),
            ),
          ),
        ),
        if (words > 0)
          Positioned.fill(
            child: ClipRect(
              clipper: _RightOf(edge),
              child: Stack(
                children: [
                  Positioned(
                    left: wordsLeft,
                    top: 0,
                    bottom: 0,
                    width: wordsWidth,
                    child: Opacity(
                      opacity: words,
                      child: _Wordmark(radius: lockRadius),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Clips to everything right of [left].
class _RightOf extends CustomClipper<Rect> {
  const _RightOf(this.left);

  final double left;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(left, 0, math.max(left, size.width), size.height);

  @override
  bool shouldReclip(_RightOf oldClipper) => oldClipper.left != left;
}

/// "wiremit" over "smart money solutions", both stretched to the same width as
/// in the logo.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final text = context.wmText.displaySmall!.copyWith(
      height: 1,
      letterSpacing: 0,
      leadingDistribution: TextLeadingDistribution.even,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittedBox(
          fit: BoxFit.fitWidth,
          child: Text(
            'wiremit',
            textScaler: TextScaler.noScaling,
            style: text.copyWith(
              color: LaunchIntroTokens.wordmark,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        SizedBox(height: radius * 0.16),
        FittedBox(
          fit: BoxFit.fitWidth,
          child: Text(
            'smart money solutions',
            textScaler: TextScaler.noScaling,
            style: text.copyWith(
              color: LaunchIntroTokens.tagline,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

/// The coin mark the launch intro lands on, drawn on a dark background.
///
/// While the intro covers the screen it stays hidden, so that the intro's own
/// coins can fly into its place. Once they land it takes over in the same
/// place and pose, then floats and sways gently. With reduced motion it holds
/// still. The coin radius is a fifth of [size], as in [WmCoinPainter].
class WiremitLaunchLogo extends StatefulWidget {
  const WiremitLaunchLogo({super.key, required this.size});

  final double size;

  @override
  State<WiremitLaunchLogo> createState() => _WiremitLaunchLogoState();
}

class _WiremitLaunchLogoState extends State<WiremitLaunchLogo>
    with SingleTickerProviderStateMixin {
  final _key = GlobalKey();
  late final Ticker _ticker = createTicker(
    (elapsed) => _pose.value = WmCoinPose.idle(_seconds(elapsed)),
  );
  final _pose = ValueNotifier(WmCoinPose.still);
  LaunchHandoff? _handoff;

  bool get _landed => _handoff == null || _handoff!.stage == LaunchStage.landed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final handoff = LaunchHandoff.maybeOf(context);
    if (handoff != _handoff) {
      if (_handoff?._target == _key) _handoff!._target = null;
      _handoff = handoff;
      handoff?._target = _key;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_ticker.isActive) _ticker.stop();
      _pose.value = WmCoinPose.still;
    } else if (_landed && !_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    if (_handoff?._target == _key) _handoff!._target = null;
    _ticker.dispose();
    _pose.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Opacity(
        opacity: _landed ? 1 : 0,
        child: SizedBox.square(
          key: _key,
          dimension: widget.size,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: WmCoinPainter(pose: _pose, onDark: true),
            ),
          ),
        ),
      ),
    );
  }
}

double _seconds(Duration d) =>
    d.inMicroseconds / Duration.microsecondsPerSecond;
