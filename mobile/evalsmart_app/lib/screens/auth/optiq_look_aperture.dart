import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/* ══ OptiQ aperture that watches the cursor ═══════════════════════════
   The finished aperture from the intro Lottie, sitting on a ball that turns
   toward the pointer. Drop it in where the Lottie ends (see the patch in
   login_screen.dart) and it carries on from the Lottie's last frame.

   ── ON THE BALL, NOT IN FRONT OF IT ─────────────────────────────────
   Sliding a flat mark toward the pointer reads as a sticker on a disc.
   Here the aperture is a decal on a sphere: looking left turns the ball, so
   the whole mark travels along the curve, narrows as it nears the rim and
   its blades bend with it. Every blade edge is carried onto the sphere and
   projected back, which is what makes a flat drawing read as something round.

   One turn (yaw and pitch) is the state, sprung toward where the pointer is.
   It relaxes back to facing you when the pointer stops moving, and the iris
   closes and reopens on its own now and then.

   Technique adapted from Bencho's Eye tracker (MIT, bencho.dev/licence).
   The aperture drawing is OptiQ's own.

   ── IT PICKS UP EXACTLY WHERE THE LOTTIE STOPS ──────────────────────
   Everything below is copied from the last frame of
   assets/animations/optiq_aperture_dark_ui.json: the blade outline, the six
   rotations, each blade's gradient, the white ring, the glow behind it. At
   rest it is that frame, pixel for pixel. The things a flat Lottie frame
   leaves out (the groove between blades and ring, the dark lens in the
   opening, the shading that makes it round) fade in over the first 700 ms,
   so there is no pop at the handoff.

   ── DRAWN, NEVER REBUILT ─────────────────────────────────────────────
   The painter listens to a notifier and repaints; no widget is rebuilt on a
   pointer move. The ticker runs only while something is moving and parks
   itself when everything has settled. */

/// The aperture, turning to follow the pointer anywhere on screen.
///
/// [size] is the square the Lottie occupies (the Lottie's 512-unit canvas is
/// scaled into it), so this can replace the Lottie widget one for one.
class OptiqLookAperture extends StatefulWidget {
  const OptiqLookAperture({
    super.key,
    required this.size,
    this.follow = 70,
    this.bounce = 30,
    this.idle = false,
    this.still = false,
  });

  final double size;

  /// How far the ball turns toward the pointer, 0..100.
  final double follow;

  /// How much the turn overshoots and settles, 0..100.
  final double bounce;

  /// A mark rather than a toy: ignores the pointer, looks straight ahead,
  /// glances somewhere every five seconds and blinks every two.
  final bool idle;

  /// Facing front for good: ignores the pointer, never blinks, draws the
  /// finished shaded mark straight away (no fade-in). For the left panel.
  final bool still;

  @override
  State<OptiqLookAperture> createState() => _OptiqLookApertureState();
}

// ── the drawing, in the Lottie's own units (a 512 canvas, centre at 0,0) ──
const double _ball = 200; // the ring's outer edge: the ball
const double _bladeR = 150; // blades reach this far
const double _grooveR = 166; // ring's inner edge; the groove sits between
const double _ringMid = 183; // centre line of the 34-wide ring
const double _tiltDeg = 64; // a corner look rolls the mark, like the logo's lean
const double _handoffMs = 700;
const double _blinkMs = 200;

const Color _ringColor = Color(0xFFEEF3FC);

// The glow behind the ring: widths 46, 58, 70, 82 at these opacities.
const List<List<double>> _glow = [
  [82, 0.024],
  [70, 0.042],
  [58, 0.066],
  [46, 0.096],
];

// Gradient run along each blade, in the blade's own (unrotated) space.
const Offset _gradStart = Offset(-70, -125);
const Offset _gradEnd = Offset(75, -40);

class _Blade {
  const _Blade(this.rotation, this.light, this.deep);
  final double rotation;
  final Color light;
  final Color deep;
}

// Listed top blade first, as in the Lottie; drawn last to first.
const List<_Blade> _blades = [
  _Blade(0, Color(0xFF7597FF), Color(0xFF2F51EB)),
  _Blade(60, Color(0xFF5F83FF), Color(0xFF233FD5)),
  _Blade(120, Color(0xFF5277FF), Color(0xFF1B35C8)),
  _Blade(180, Color(0xFF5C80FF), Color(0xFF213CD2)),
  _Blade(240, Color(0xFF7294FF), Color(0xFF2D4EE8)),
  _Blade(300, Color(0xFF7FA0FF), Color(0xFF3558F5)),
];

// ── small maths ──
double _c(double v, double a, double b) => v < a ? a : (v > b ? b : v);

double _easeOut(double t) {
  final u = 1 - t;
  return 1 - u * u * u;
}

double _tanh(double v) {
  if (v > 20) return 1.0;
  if (v < -20) return -1.0;
  final e = math.exp(2 * v);
  return (e - 1) / (e + 1);
}

/// One blade's outline, in its own space. The top edge is the Lottie's own
/// curve (an arc of the outer circle); [iris] pulls the two inner corners
/// toward the centre, so 1 is the open aperture and a small value is a blink.
/// Edges are cut into pieces: a straight line on a ball is not straight once
/// the ball is turned.
List<Offset> _bladeOutline(double iris) {
  const a = Offset(-75, -129.9);
  const c1 = Offset(-28.6, -156.7);
  const c2 = Offset(28.6, -156.7);
  const b = Offset(75, -129.9);
  final v2 = Offset(-4 * iris, -67 * iris);
  final v3 = Offset(-60 * iris, -30 * iris);
  final pts = <Offset>[];
  for (var i = 0; i < 14; i++) {
    final t = i / 14;
    final u = 1 - t;
    pts.add(Offset(
      u * u * u * a.dx + 3 * u * u * t * c1.dx + 3 * u * t * t * c2.dx + t * t * t * b.dx,
      u * u * u * a.dy + 3 * u * u * t * c1.dy + 3 * u * t * t * c2.dy + t * t * t * b.dy,
    ));
  }
  void edge(Offset p, Offset q, int n) {
    for (var i = 0; i < n; i++) {
      pts.add(Offset.lerp(p, q, i / n)!);
    }
  }

  edge(b, v2, 10);
  edge(v2, v3, 6);
  edge(v3, a, 10);
  return pts;
}

List<Offset> _circle(double r, int n) => [
      for (var i = 0; i < n; i++)
        Offset(r * math.cos(i / n * 2 * math.pi), r * math.sin(i / n * 2 * math.pi)),
    ];

/// The turn: roll the mark in its own plane (the diagonal lean), swing it
/// about the vertical (yaw) and the horizontal (pitch), keep x and y. A point
/// that has gone round the back is laid on the rim, not drawn through the ball.
class _Turn {
  _Turn(double x, double y) {
    final yaw = math.asin(_c(x, -0.92, 0.92));
    final pitch = -math.asin(_c(y, -0.92, 0.92));
    final roll = _tiltDeg * x * y * math.pi / 180;
    cy = math.cos(yaw);
    sy = math.sin(yaw);
    cp = math.cos(pitch);
    sp = math.sin(pitch);
    cr = math.cos(roll);
    sr = math.sin(roll);
  }

  late final double cy, sy, cp, sp, cr, sr;

  Offset project(Offset p) {
    final u = p.dx / _ball;
    final v = p.dy / _ball;
    final w = math.sqrt(math.max(0.0, 1 - u * u - v * v));
    final ur = u * cr - v * sr;
    final vr = u * sr + v * cr;
    final x1 = ur * cy + w * sy;
    final z1 = -ur * sy + w * cy;
    final y2 = vr * cp - z1 * sp;
    final z2 = vr * sp + z1 * cp;
    var px = x1;
    var py = y2;
    if (z2 < 0) {
      final len = math.sqrt(px * px + py * py);
      final l = len == 0 ? 1.0 : len;
      px /= l;
      py /= l;
    }
    return Offset(px * _ball, py * _ball);
  }
}

/// Everything the painter reads. Plain numbers, written by the state each
/// frame; nothing here is a widget.
class _Look {
  double x = 0, y = 0, vx = 0, vy = 0, tx = 0, ty = 0;
  double now = 0;
  double blinkAt = -1e9;
}

class _OptiqLookApertureState extends State<OptiqLookAperture>
    with SingleTickerProviderStateMixin {
  final _Look _look = _Look();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker(_onTick);
  final Stopwatch _clock = Stopwatch()..start();
  final math.Random _rng = math.Random();

  Timer? _blinkTimer;
  Timer? _glanceTimer;
  Timer? _touchRest;
  Timer? _returnTimer;
  Duration _lastElapsed = Duration.zero;
  bool _still = false;

  double get _now => _clock.elapsedMicroseconds / 1000.0;

  @override
  void initState() {
    super.initState();
    if (widget.still) {
      _look.now = _handoffMs; // groove, lens and shading fully in
      return;
    }
    // A global route hears every pointer on the screen, not just those over
    // this widget, and it takes no part in hit testing, so the Get Started
    // button underneath keeps working.
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    _wake();
    _scheduleBlink();
    if (widget.idle) _startIdle();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A preference, not a live input: with reduced motion the aperture stays
    // on the Lottie's last frame and never moves.
    _still = MediaQuery.of(context).disableAnimations;
  }

  @override
  void didUpdateWidget(covariant OptiqLookAperture oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.idle != widget.idle) {
      _glanceTimer?.cancel();
      _rest();
      if (widget.idle) _startIdle();
    }
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _blinkTimer?.cancel();
    _glanceTimer?.cancel();
    _touchRest?.cancel();
    _returnTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _wake() {
    if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  /// One spring for both axes. Frames, not milliseconds: dt is in sixtieths
  /// of a second and the damping is applied per step, so a dropped frame costs
  /// the same as the two it replaced. Parks itself once everything has settled.
  void _onTick(Duration elapsed) {
    final dtMs = (elapsed - _lastElapsed).inMicroseconds / 1000.0;
    _lastElapsed = elapsed;
    final dt = dtMs <= 0 ? 1.0 : math.min(2.5, dtMs / 16.67);
    final l = _look;
    l.now = _now;

    if (_still) {
      l.x = l.tx;
      l.y = l.ty;
      l.vx = 0;
      l.vy = 0;
    } else {
      const k = 0.06;
      final d = 0.34 - (_c(widget.bounce, 0, 100) / 100) * 0.22;
      l.vx += ((l.tx - l.x) * k - l.vx * d) * dt;
      l.vy += ((l.ty - l.y) * k - l.vy * d) * dt;
      l.x += l.vx * dt;
      l.y += l.vy * dt;
    }
    _frame.value++;

    final settled = (l.tx - l.x).abs() < 0.0008 &&
        (l.ty - l.y).abs() < 0.0008 &&
        l.vx.abs() < 0.0008 &&
        l.vy.abs() < 0.0008;
    final blinking = l.now - l.blinkAt < _blinkMs;
    final fadingIn = l.now < _handoffMs;
    if (settled && !blinking && !fadingIn) {
      l.x = l.tx;
      l.y = l.ty;
      l.vx = 0;
      l.vy = 0;
      _frame.value++;
      _ticker.stop();
    }
  }

  // ── the face goes where you are ──────────────────────────────────────
  // A spot out along the pointer's direction, further the further away you
  // are: on top of the mark the face is dead centre, near the edge of the
  // screen it is out by the rim, turned.
  void _onPointer(PointerEvent e) {
    if (e is PointerHoverEvent || e is PointerMoveEvent || e is PointerDownEvent) {
      _touchRest?.cancel();
      _aim(e.position);
    } else if (e is PointerExitEvent || e is PointerRemovedEvent) {
      _rest();
    } else if (e is PointerUpEvent && e.kind == PointerDeviceKind.touch) {
      _touchRest?.cancel();
      _touchRest = Timer(const Duration(milliseconds: 900), _rest);
    }
  }

  void _aim(Offset global) {
    if (widget.idle || !mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final center = box.localToGlobal(box.size.center(Offset.zero));
    final screen = MediaQuery.of(context).size;
    final dx = global.dx - center.dx;
    final dy = global.dy - center.dy;
    final d = math.sqrt(dx * dx + dy * dy);
    final dd = d == 0 ? 1.0 : d;
    final reach = math.max(60.0, math.min(screen.width, screen.height) * 0.28);
    final far = math.min(
      0.85,
      _tanh(d / reach) * (_c(widget.follow, 0, 100) / 100) * 1.5,
    );
    _look.tx = dx / dd * far;
    _look.ty = dy / dd * far;
    _wake();
    // If the pointer leaves the window or goes still, face front again.
    _returnTimer?.cancel();
    _returnTimer = Timer(const Duration(seconds: 4), _rest);
  }

  void _rest() {
    _look.tx = 0;
    _look.ty = 0;
    _wake();
  }

  // ── a blink on its own now and then ──────────────────────────────────
  void _scheduleBlink() {
    _blinkTimer?.cancel();
    final wait = widget.idle ? 2000 : 2600 + _rng.nextInt(3200);
    _blinkTimer = Timer(Duration(milliseconds: wait), () {
      if (!mounted) return;
      if (!_still) {
        _look.blinkAt = _now;
        _wake();
      }
      _scheduleBlink();
    });
  }

  // ── idle: straight ahead, and now and then a glance ──────────────────
  void _startIdle() {
    _glanceTimer?.cancel();
    _glanceTimer = Timer(const Duration(milliseconds: 1200), _glance);
  }

  void _glance() {
    if (!mounted || !widget.idle) return;
    final a = _rng.nextDouble() * math.pi * 2;
    final far = 0.45 + _rng.nextDouble() * 0.25;
    _look.tx = math.cos(a) * far;
    _look.ty = math.sin(a) * far;
    _wake();
    _glanceTimer = Timer(const Duration(milliseconds: 900), () {
      _rest();
      _glanceTimer = Timer(const Duration(milliseconds: 4100), _glance);
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _AperturePainter(_look, _frame),
        ),
      ),
    );
  }
}

class _AperturePainter extends CustomPainter {
  _AperturePainter(this.look, Listenable repaint) : super(repaint: repaint);

  final _Look look;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 512.0;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);

    // What a flat Lottie frame lacks fades in after the handoff.
    final ramp = _easeOut(_c(look.now / _handoffMs, 0, 1));
    final turn = _Turn(look.x, look.y);

    // The iris: a blink is it closing and reopening, 200 ms.
    var lid = 1.0;
    final since = look.now - look.blinkAt;
    if (since >= 0 && since < _blinkMs) {
      lid = 1 - 0.92 * math.sin(since / _blinkMs * math.pi);
    }
    final iris = math.max(0.06, lid);

    // 1. the glow behind the ring
    for (final g in _glow) {
      canvas.drawCircle(
        Offset.zero,
        _ringMid,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = g[0]
          ..color = Color.fromRGBO(255, 255, 255, g[1]),
      );
    }

    // 2. the ball. The groove and the lens start as holes in it (the Lottie
    //    shows the photo through them) and fill in as the ramp rises.
    final outer = [for (final p in _circle(_grooveR, 48)) turn.project(p)];
    final inner = [for (final p in _circle(_bladeR, 48)) turn.project(p)];
    final groove = Path()
      ..fillType = PathFillType.evenOdd
      ..addPolygon(outer, true)
      ..addPolygon(inner, true);
    final lens = Path()..addPolygon(inner, true);

    canvas.saveLayer(Rect.fromCircle(center: Offset.zero, radius: _ball + 4), Paint());
    canvas.drawCircle(Offset.zero, _ball, Paint()..color = _ringColor);
    if (ramp < 1) {
      final cut = Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, 1 - ramp);
      canvas.drawPath(groove, cut);
      canvas.drawPath(lens, cut);
    }
    canvas.restore();

    if (ramp > 0) {
      canvas.drawPath(groove, Paint()..color = Color.fromRGBO(33, 75, 120, 0.92 * ramp));
      canvas.drawPath(
        lens,
        Paint()
          ..shader = ui.Gradient.radial(
            turn.project(Offset.zero),
            _bladeR,
            [
              Color.fromRGBO(47, 83, 136, ramp),
              Color.fromRGBO(26, 55, 104, ramp),
              Color.fromRGBO(14, 33, 70, ramp),
            ],
            const [0.0, 0.5, 1.0],
          ),
      );
    }

    // 3. the six blades, last one first so the top blade lands on top
    final outline = _bladeOutline(iris);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..color = const Color.fromRGBO(255, 255, 255, 0.55);
    for (var i = _blades.length - 1; i >= 0; i--) {
      final blade = _blades[i];
      final a = blade.rotation * math.pi / 180;
      final ca = math.cos(a);
      final sa = math.sin(a);
      Offset place(Offset p) =>
          turn.project(Offset(p.dx * ca - p.dy * sa, p.dx * sa + p.dy * ca));
      final path = Path()..addPolygon([for (final p in outline) place(p)], true);
      canvas.drawPath(
        path,
        Paint()
          ..isAntiAlias = true
          ..shader = ui.Gradient.linear(
            place(_gradStart),
            place(_gradEnd),
            [blade.light, blade.deep],
            const [0.0, 1.0],
          ),
      );
      canvas.drawPath(path, edge);
    }

    // 4. the shading that makes it round: a highlight up-left, darker toward
    //    the rim
    canvas.drawCircle(
      Offset.zero,
      _ball,
      Paint()
        ..shader = ui.Gradient.radial(
          const Offset(-56, -80),
          340,
          [
            Color.fromRGBO(255, 255, 255, 0.22 * ramp),
            const Color.fromRGBO(255, 255, 255, 0),
            const Color.fromRGBO(10, 30, 70, 0),
            Color.fromRGBO(10, 30, 70, 0.32 * ramp),
          ],
          const [0.0, 0.45, 0.72, 1.0],
        ),
    );

    canvas.restore();
  }

  // Repainting is driven by the notifier, not by a new painter.
  @override
  bool shouldRepaint(covariant _AperturePainter oldDelegate) => false;
}
