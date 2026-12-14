import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../constants/wm_tokens.dart';
import '../theme/wm_palette.dart';

/// Where one coin of the Wiremit mark sits and which way it faces.
///
/// Scene units are coin radii. x runs right, y runs down and z runs away from
/// the viewer, so the coin's face points at the viewer when [spin] and [tilt]
/// are both zero.
@immutable
final class WmCoinPlacement {
  const WmCoinPlacement({
    this.x = 0,
    this.y = 0,
    this.z = 0,
    this.spin = 0,
    this.tilt = 0,
  });

  final double x;
  final double y;
  final double z;

  /// Turn about the coin's own vertical axis, in radians. π shows the reverse.
  final double spin;

  /// Turn about the coin's own horizontal axis, in radians.
  final double tilt;

  static WmCoinPlacement lerp(WmCoinPlacement a, WmCoinPlacement b, double t) =>
      WmCoinPlacement(
        x: _mix(a.x, b.x, t),
        y: _mix(a.y, b.y, t),
        z: _mix(a.z, b.z, t),
        spin: _mix(a.spin, b.spin, t),
        tilt: _mix(a.tilt, b.tilt, t),
      );
}

/// A frame of the two-coin Wiremit mark: both coins plus the turn, lift and
/// distance of the pair as a whole.
///
/// The named constructors are the choreography. [mark] is the brand lockup,
/// [exchange] is the loop that plays while something loads, [arrival] tosses
/// the pair in at launch, and [still] stands in when motion is reduced.
@immutable
final class WmCoinPose {
  const WmCoinPose({
    required this.front,
    required this.back,
    this.yaw = 0,
    this.pitch = 0,
    this.lift = 0,
    this.depth = 0,
    this.glow = 1,
  });

  /// The coin carrying the exchange arrows, in front and to the left at rest.
  final WmCoinPlacement front;

  /// The plain coin, behind and to the right at rest.
  final WmCoinPlacement back;

  /// Turn of the pair about the vertical axis through its centre, in radians.
  final double yaw;

  /// Tilt of the pair towards the viewer, in radians. Negative shows the top.
  final double pitch;

  /// Vertical offset of the pair. Negative raises it.
  final double lift;

  /// Distance of the pair beyond its resting depth.
  final double depth;

  /// Strength of the halo and ground shadow, from 0 to 1.
  final double glow;

  // The rest positions: the back coin peeks out to the right by about half a
  // radius, as in the logo, and sits far enough behind to clear the front one.
  static const _restX = 0.27;
  static const _restZ = 0.16;
  static final _restRadius = math.sqrt(_restX * _restX + _restZ * _restZ);
  static final _restAngle = math.atan2(_restZ, _restX);

  /// The brand lockup: both coins face the viewer, exactly as in the logo.
  static const mark = WmCoinPose(
    front: WmCoinPlacement(x: -_restX, z: -_restZ),
    back: WmCoinPlacement(x: _restX, z: _restZ),
  );

  /// The mark with each coin turned a little in place, so the rims show
  /// without any motion. The coins keep the logo's arrangement: turning the
  /// pair instead would slide the plain coin behind the arrow coin, or past
  /// about half a radian, in front of it.
  static const still = WmCoinPose(
    front: WmCoinPlacement(x: -_restX, z: -_restZ, spin: _stillSpin),
    back: WmCoinPlacement(x: _restX, z: _restZ, spin: _stillSpin),
    pitch: -0.18,
  );

  /// How far each coin of [still] is turned. Turning this way brings the
  /// coins' right edges forward, which parts their faces further, so the two
  /// can never touch.
  static const _stillSpin = 0.26;

  static const _turnMs = 1400;
  static const _restMs = 500;

  /// How long one turn of [exchange] takes: part, orbit and close.
  static const turn = Duration(milliseconds: _turnMs);

  /// How long the coins rest in the mark's arrangement between turns.
  static const rest = Duration(milliseconds: _restMs);

  /// One turn and one rest: the period of [exchange].
  static const cycle = Duration(milliseconds: _turnMs + _restMs);

  /// Whether [exchange] has the coins resting at [seconds]: a moment to leave
  /// the loop without a jump.
  static bool restingAt(double seconds) =>
      seconds % _seconds(cycle) >= _seconds(turn);

  /// The loading loop, [seconds] into it: money changing hands. The coins part,
  /// circle each other once, flipping as they go, and close up again in the
  /// mark's arrangement, where they rest before the next turn.
  ///
  /// They part to more than a coin's width before they begin to turn, and close
  /// only once they are facing the viewer again, so two spinning coins never
  /// pass through each other. The pair sways throughout, so the rims catch the
  /// light; the sway grows in from nothing, so the loop can begin from [mark]
  /// without a jump.
  factory WmCoinPose.exchange(double seconds) {
    final local = seconds % _seconds(cycle);
    final u = math.min(local / _seconds(turn), 1.0);
    final apart = _smoothstep(0, 0.3, u) * (1 - _smoothstep(0.7, 1, u));
    final around = _easeInOutCubic(((u - 0.12) / 0.76).clamp(0.0, 1.0));
    final radius = _restRadius + (1.16 - _restRadius) * apart;
    final angle = _restAngle - math.pi * 2 * around;
    final hop = math.sin(math.pi * around);
    final settle = _easeInOutCubic((seconds / 0.9).clamp(0.0, 1.0));
    return WmCoinPose(
      front: WmCoinPlacement(
        x: radius * math.cos(angle + math.pi),
        y: -0.3 * hop,
        z: radius * math.sin(angle + math.pi),
        // Wrapped, so a resting coin's spin is 0 rather than a full turn, and
        // easing from a rest into the mark does not unwind it.
        spin: (math.pi * 2 * around) % (math.pi * 2),
      ),
      back: WmCoinPlacement(
        x: radius * math.cos(angle),
        y: 0.18 * hop,
        z: radius * math.sin(angle),
        spin: (-math.pi * 2 * around) % (math.pi * 2),
      ),
      // Leans towards turns that keep the arrow coin in front.
      yaw: settle * (-0.12 + 0.32 * math.sin(seconds * math.pi * 2 / 3.4)),
      pitch: -0.16 * settle - 0.22 * apart,
    );
  }

  /// The turned mark at ease, [seconds] in, for a logo that stays on screen.
  /// The pair floats and each coin sways a little in place, always in the
  /// logo's arrangement, so neither coin slides over the other. Begins from
  /// [still] without a jump.
  factory WmCoinPose.idle(double seconds) {
    final settle = _easeInOutCubic((seconds / 1.2).clamp(0.0, 1.0));
    final phase = seconds * math.pi * 2;
    final spin = _stillSpin + settle * 0.1 * math.sin(phase / 5.5);
    return WmCoinPose(
      front: WmCoinPlacement(x: -_restX, z: -_restZ, spin: spin),
      back: WmCoinPlacement(x: _restX, z: _restZ, spin: spin),
      pitch: still.pitch + settle * 0.05 * math.sin(phase / 4.1),
      lift: settle * -0.07 * math.sin(phase / 3.2),
    );
  }

  /// The launch toss, with [t] running from 0 to 1. The pair falls in from the
  /// distance as one, spinning, and lands in the mark's arrangement.
  factory WmCoinPose.arrival(double t) {
    final p = t.clamp(0.0, 1.0);
    final fall = _easeOutCubic(p);
    final away = 1 - fall;
    return WmCoinPose(
      front: mark.front,
      back: mark.back,
      yaw: -away * math.pi * 5,
      pitch: -0.7 * away * away,
      lift: -1.1 * away * away,
      depth: 16 * away * away,
      glow: _easeInOutCubic(p),
    );
  }

  static WmCoinPose lerp(WmCoinPose a, WmCoinPose b, double t) => WmCoinPose(
    front: WmCoinPlacement.lerp(a.front, b.front, t),
    back: WmCoinPlacement.lerp(a.back, b.back, t),
    yaw: _mix(a.yaw, b.yaw, t),
    pitch: _mix(a.pitch, b.pitch, t),
    lift: _mix(a.lift, b.lift, t),
    depth: _mix(a.depth, b.depth, t),
    glow: _mix(a.glow, b.glow, t),
  );
}

/// Paints the Wiremit mark as two lit, solid coins in perspective.
///
/// Geometry is real: each coin is a cylinder whose rim is built from facets,
/// shaded by their angle to a light above and to the left of the viewer, and
/// whose faces are drawn through a perspective transform. The two coins are
/// drawn farthest first. Repaints whenever [pose] changes, without rebuilding
/// any widgets.
///
/// The scene is sized to the paint area: one coin radius is a fifth of the
/// shorter side at rest depth, which leaves room for the [WmCoinPose.exchange]
/// swing.
class WmCoinPainter extends CustomPainter {
  WmCoinPainter({required this.pose, required this.onDark})
    : super(repaint: pose);

  final ValueListenable<WmCoinPose> pose;

  /// Whether the mark sits on a dark background, which takes a stronger halo
  /// and shadow.
  final bool onDark;

  /// The painted radius of a coin at rest depth, for a paint area of [size].
  static double radiusFor(Size size) => size.shortestSide / 5;

  /// How far [WmCoinPose.mark] reaches left and right of the paint area's
  /// centre, in units of [radiusFor]. Lays out a wordmark beside the mark.
  static ({double left, double right}) get markReach {
    double reach(double x, double z) => (x + 1) * _camera / (_camera + z);
    return (
      left: reach(WmCoinPose._restX, -WmCoinPose._restZ - _halfThickness),
      right: reach(WmCoinPose._restX, WmCoinPose._restZ - _halfThickness),
    );
  }

  /// Coin radii from the camera to the pair's centre. Close enough to give
  /// real perspective; far enough not to distort the logo.
  static const _camera = 7.0;
  static const _halfThickness = 0.075;
  static const _facets = 72;

  /// Face artwork is drawn at this many logical units per coin radius, which
  /// keeps curve flattening fine under the perspective transform.
  static const _art = 100.0;

  static final _light = _V3(-0.45, -0.62, -0.64).normalized;
  static final _rimCos = List.generate(
    _facets + 1,
    (i) => math.cos(i * 2 * math.pi / _facets),
  );
  static final _rimSin = List.generate(
    _facets + 1,
    (i) => math.sin(i * 2 * math.pi / _facets),
  );
  static final _arrows = _arrowPath();
  static final _mirroredArrows = _arrows.transform(
    Float64List.fromList([-1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final frame = pose.value;
    final unit = radiusFor(size);
    final scene = _Scene(
      centre: size.center(Offset.zero),
      focal: unit * _camera,
      group: _M3.rotateX(frame.pitch) * _M3.rotateY(frame.yaw),
      offset: _V3(0, frame.lift, frame.depth),
    );

    _paintHalo(canvas, scene, unit, frame);

    final coins = [
      scene.place(frame.back, marked: false),
      scene.place(frame.front, marked: true),
    ]..sort((a, b) => b.origin.z.compareTo(a.origin.z));
    for (final coin in coins) {
      _paintCoin(canvas, scene, coin);
    }
  }

  void _paintHalo(Canvas canvas, _Scene scene, double unit, WmCoinPose frame) {
    if (frame.glow <= 0) return;
    final centre = scene.project(scene.offset);
    final scale = _camera / (_camera + frame.depth);
    final halo = unit * 2.5 * scale;
    canvas.drawCircle(
      centre,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            WmPalette.brandGreen.withValues(
              alpha: (onDark ? 0.26 : 0.14) * frame.glow,
            ),
            WmPalette.brandGreen.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: halo)),
    );

    // A soft contact shadow on an unseen floor beneath the pair. It tightens
    // and darkens as the pair comes down to it.
    final floor = scene.project(_V3(0, 1.55, frame.depth));
    final height = (-frame.lift).clamp(0.0, 4.0);
    final spread = unit * 1.9 * scale * (1 + 0.25 * height);
    final strength = (onDark ? 0.5 : 0.22) * frame.glow / (1 + height);
    // A circle squashed into an ellipse, so the gradient follows its shape.
    canvas.save();
    canvas.translate(floor.dx, floor.dy);
    canvas.scale(1, 0.16);
    canvas.drawCircle(
      Offset.zero,
      spread,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.black.withValues(alpha: strength),
            Colors.black.withValues(alpha: strength * 0.45),
            Colors.black.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: spread)),
    );
    canvas.restore();
  }

  void _paintCoin(Canvas canvas, _Scene scene, _PlacedCoin coin) {
    final axes = coin.axes;
    final normal = axes.column(2);

    // The rim: facets facing the camera, each lit by its own normal.
    final facet = Paint()..isAntiAlias = true;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < _facets; i++) {
      final outward =
          axes.column(0) * ((_rimCos[i] + _rimCos[i + 1]) / 2) +
          axes.column(1) * ((_rimSin[i] + _rimSin[i + 1]) / 2);
      final towards = scene.toCamera(coin.origin + outward);
      if (outward.dot(towards) <= 0) continue;
      final shade = _rimShade(outward, towards.normalized);
      final corners = [
        for (final (index, side) in [
          (i, -_halfThickness),
          (i + 1, -_halfThickness),
          (i + 1, _halfThickness),
          (i, _halfThickness),
        ])
          scene.project(
            coin.origin +
                axes.column(0) * _rimCos[index] +
                axes.column(1) * _rimSin[index] +
                normal * side,
          ),
      ];
      final path = Path()..addPolygon(corners, true);
      canvas.drawPath(path, facet..color = shade);
      canvas.drawPath(path, edge..color = shade);
    }

    // Whichever face points at the camera. The reverse is drawn mirrored so
    // the arrows read the right way round after a flip about the vertical.
    for (final side in [-1.0, 1.0]) {
      final centre = coin.origin + normal * (side * _halfThickness);
      final facing = normal * side;
      final towards = scene.toCamera(centre);
      if (facing.dot(towards) <= 0) continue;
      canvas.save();
      canvas.transform(scene.faceMatrix(coin, side));
      _paintFace(
        canvas,
        axes,
        facing,
        towards.normalized,
        marked: coin.marked,
        mirrored: side > 0,
      );
      canvas.restore();
    }
  }

  Color _rimShade(_V3 normal, _V3 view) {
    final diffuse = math.max(0.0, normal.dot(_light));
    final halfway = (_light + view).normalized;
    final specular = math.pow(math.max(0.0, normal.dot(halfway)), 28);
    final base = Color.lerp(_rimShadow, _rimLit, 0.18 + 0.82 * diffuse)!;
    return Color.lerp(base, Colors.white, 0.55 * specular)!;
  }

  void _paintFace(
    Canvas canvas,
    _M3 axes,
    _V3 normal,
    _V3 view, {
    required bool marked,
    required bool mirrored,
  }) {
    final diffuse = math.max(0.0, normal.dot(_light));
    final halfway = (_light + view).normalized;
    final glint = math.pow(math.max(0.0, normal.dot(halfway)), 10).toDouble();
    const disc = Rect.fromLTRB(-_art, -_art, _art, _art);

    // The light's direction within the face's own plane, in artwork units.
    final towardsLight = Offset(
      _light.dot(axes.column(0)),
      _light.dot(axes.column(1)),
    );
    final lightAngle = towardsLight.direction;
    final lightSide = towardsLight.distance == 0
        ? Offset.zero
        : towardsLight / towardsLight.distance;

    // The body of the face: deep teal, brightest towards the light.
    final body = Color.lerp(_faceShadow, _faceLit, diffuse)!;
    canvas.drawCircle(
      Offset.zero,
      _art,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(lightSide.dx * 0.5, lightSide.dy * 0.5),
          radius: 1.15,
          colors: [Color.lerp(body, Colors.white, 0.06)!, body, _faceShadow],
          stops: const [0, 0.55, 1],
        ).createShader(disc),
    );

    // A sheen that slides across the face as it turns towards the light.
    final sweep = (normal.x * 1.6 + normal.y * 0.9).clamp(-1.4, 1.4);
    canvas.drawCircle(
      Offset.zero,
      _art,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-1 + sweep, -1),
          end: Alignment(1 + sweep, 1),
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.05 + 0.1 * glint),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0.3, 0.5, 0.7],
        ).createShader(disc),
    );

    // The bevelled green ring at the edge, brightest on the side facing the
    // light.
    final ringBright = Color.lerp(_rimLit, Colors.white, 0.18 * glint)!;
    canvas.drawCircle(
      Offset.zero,
      93,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..shader = SweepGradient(
          transform: GradientRotation(lightAngle),
          colors: [ringBright, _rimMid, _rimShadow, _rimMid, ringBright],
          stops: const [0, 0.25, 0.5, 0.75, 1],
        ).createShader(disc),
    );
    canvas.drawCircle(
      Offset.zero,
      86.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.black.withValues(alpha: 0.35),
    );

    // The plain coin carries only a fine engraved circle, as the logo's back
    // coin is only an outline.
    if (!marked) {
      canvas.drawCircle(
        Offset.zero,
        64,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _rimMid.withValues(alpha: 0.3),
      );
      return;
    }

    // The exchange arrows, raised: a shadow cast away from the light, then the
    // arrows themselves in the brand green.
    final arrows = mirrored ? _mirroredArrows : _arrows;
    final arrow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6;
    canvas.drawPath(
      arrows.shift(lightSide * -3.2),
      arrow..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawPath(
      arrows,
      arrow..color = Color.lerp(_rimMid, _rimLit, 0.2 + 0.6 * glint)!,
    );
  }

  /// The two outlined arrows of the logo: one up and left, one down and right,
  /// side by side on parallel diagonals. Each has a square head whose sides run
  /// level and plumb.
  static Path _arrowPath() {
    const tail = -14.0;
    const tip = 74.0;
    const headLength = 32.0;
    const shaft = 7.0;
    const head = 32.0;
    const apart = 17.0;
    const outline = [
      (tail, -shaft),
      (tip - headLength, -shaft),
      (tip - headLength, -head),
      (tip, 0.0),
      (tip - headLength, head),
      (tip - headLength, shaft),
      (tail, shaft),
    ];
    final path = Path();
    for (final direction in [-1.0, 1.0]) {
      // Along the arrow, then across it. The up-left arrow sits below and left
      // of the centre line, the down-right one above and right: each is the
      // other turned half a circle about the centre.
      final along = Offset(direction, direction) / math.sqrt2;
      final across = Offset(direction, -direction) / math.sqrt2;
      path.addPolygon([
        for (final (a, b) in outline) along * a + across * (b + apart),
      ], true);
    }
    return path;
  }

  @override
  bool shouldRepaint(WmCoinPainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.onDark != onDark;

  static const _rimLit = Color(0xff8fe684);
  static const _rimMid = WmPalette.brandGreen;
  static const _rimShadow = Color(0xff1d5a2a);
  static const _faceLit = Color(0xff18474b);
  static const _faceShadow = Color(0xff061e22);
}

/// A loading indicator built from the Wiremit mark: two coins trading places,
/// rendered live in 3D.
///
/// Use it where there is nothing else to show yet, such as opening the app or
/// a whole panel waiting on its first data. Where the shape of the content is
/// known, a skeleton is still the better placeholder. With reduced motion the
/// coins hold a turned, still pose.
///
/// The [message] is shown under the coins and announced to assistive
/// technology. There is no percentage: a single request cannot report how far
/// along it is, and a number would only pretend to.
class WmCoinLoader extends StatefulWidget {
  const WmCoinLoader({super.key, this.message, this.size = 132});

  final String? message;

  /// The side of the square the coins are drawn in. The coins at rest take
  /// about half of it; the rest is room for them to swing.
  final double size;

  @override
  State<WmCoinLoader> createState() => _WmCoinLoaderState();
}

class _WmCoinLoaderState extends State<WmCoinLoader>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _pose = ValueNotifier(WmCoinPose.mark);

  void _tick(Duration elapsed) {
    _pose.value = WmCoinPose.exchange(
      elapsed.inMicroseconds / Duration.microsecondsPerSecond,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_ticker.isActive) _ticker.stop();
      _pose.value = WmCoinPose.still;
    } else if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pose.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    return Semantics(
      container: true,
      liveRegion: true,
      label: message ?? 'Loading',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: WmCoinPainter(
                pose: _pose,
                onDark: Theme.of(context).brightness == Brightness.dark,
              ),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: WmTokens.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.wmText.titleSmall?.copyWith(
                color: context.wmColors.secondaryInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

final class _Scene {
  _Scene({
    required this.centre,
    required this.focal,
    required this.group,
    required this.offset,
  });

  final Offset centre;
  final double focal;
  final _M3 group;
  final _V3 offset;

  _PlacedCoin place(WmCoinPlacement coin, {required bool marked}) =>
      _PlacedCoin(
        marked: marked,
        origin: group.apply(_V3(coin.x, coin.y, coin.z)) + offset,
        axes: group * _M3.rotateY(coin.spin) * _M3.rotateX(coin.tilt),
      );

  /// From a point to the camera, which sits [WmCoinPainter._camera] in front
  /// of the origin.
  _V3 toCamera(_V3 point) =>
      _V3(-point.x, -point.y, -(point.z + WmCoinPainter._camera));

  Offset project(_V3 point) {
    final w = point.z + WmCoinPainter._camera;
    return centre + Offset(point.x, point.y) * (focal / w);
  }

  /// Maps face artwork, drawn at [WmCoinPainter._art] units per radius, onto
  /// the face of [coin] on [side] (-1 front, 1 back) in perspective.
  Float64List faceMatrix(_PlacedCoin coin, double side) {
    final u = coin.axes.column(0) * (1 / WmCoinPainter._art);
    final v = coin.axes.column(1) * (1 / WmCoinPainter._art);
    final o =
        coin.origin +
        coin.axes.column(2) * (side * WmCoinPainter._halfThickness);
    final w = o.z + WmCoinPainter._camera;
    final cx = centre.dx;
    final cy = centre.dy;
    // Column-major. Screen x and y are divided by the depth row (w).
    return Float64List.fromList([
      focal * u.x + cx * u.z, focal * u.y + cy * u.z, 0, u.z, //
      focal * v.x + cx * v.z, focal * v.y + cy * v.z, 0, v.z, //
      0, 0, 1, 0, //
      focal * o.x + cx * w, focal * o.y + cy * w, 0, w, //
    ]);
  }
}

final class _PlacedCoin {
  const _PlacedCoin({
    required this.origin,
    required this.axes,
    required this.marked,
  });

  final _V3 origin;

  /// Whether this is the coin that carries the arrows.
  final bool marked;

  /// The coin's own right, down and outward axes, as columns.
  final _M3 axes;
}

final class _V3 {
  const _V3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  _V3 operator +(_V3 other) => _V3(x + other.x, y + other.y, z + other.z);
  _V3 operator *(double scale) => _V3(x * scale, y * scale, z * scale);
  double dot(_V3 other) => x * other.x + y * other.y + z * other.z;

  _V3 get normalized {
    final length = math.sqrt(dot(this));
    return length == 0 ? this : this * (1 / length);
  }
}

/// A 3 × 3 rotation, row-major.
final class _M3 {
  const _M3(this.m);

  final List<double> m;

  static _M3 rotateX(double a) {
    final c = math.cos(a);
    final s = math.sin(a);
    return _M3([1, 0, 0, 0, c, -s, 0, s, c]);
  }

  static _M3 rotateY(double a) {
    final c = math.cos(a);
    final s = math.sin(a);
    return _M3([c, 0, s, 0, 1, 0, -s, 0, c]);
  }

  _M3 operator *(_M3 o) => _M3([
    for (var r = 0; r < 3; r++)
      for (var c = 0; c < 3; c++)
        m[r * 3] * o.m[c] +
            m[r * 3 + 1] * o.m[3 + c] +
            m[r * 3 + 2] * o.m[6 + c],
  ]);

  _V3 apply(_V3 v) => _V3(
    m[0] * v.x + m[1] * v.y + m[2] * v.z,
    m[3] * v.x + m[4] * v.y + m[5] * v.z,
    m[6] * v.x + m[7] * v.y + m[8] * v.z,
  );

  _V3 column(int c) => _V3(m[c], m[3 + c], m[6 + c]);
}

double _mix(double a, double b, double t) => a + (b - a) * t;

double _seconds(Duration d) =>
    d.inMicroseconds / Duration.microsecondsPerSecond;

double _easeInOutCubic(double t) =>
    t < 0.5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3).toDouble() / 2;

double _easeOutCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();

double _smoothstep(double from, double to, double t) {
  final x = ((t - from) / (to - from)).clamp(0.0, 1.0);
  return x * x * (3 - 2 * x);
}
