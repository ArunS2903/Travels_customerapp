import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// The three scenes of the first-run tour.
///
/// Each one is drawn rather than photographed, for three reasons that matter on
/// this screen in particular: the tour is the very first thing a customer sees,
/// so it must render before any network call has succeeded; it is shown on a
/// handset of unknown size, and vector art is sharp at every one of them
/// without shipping three densities of three bitmaps; and the palette is the
/// brand's own, so the artwork cannot drift out of step with the theme the way
/// a stock photograph would.
enum OnboardingScene {
  /// A map with a route drawn between a pickup and a destination.
  planRoute,

  /// A sedan above a row of fare options, one of them chosen.
  chooseVehicle,

  /// The same car part-way along its route, with an update arriving.
  followRide,
}

/// One tour illustration, framed identically whichever scene it draws.
///
/// The frame is the thing that keeps the three pages looking like a set: same
/// aspect ratio, same corner radius, same shadow, same inset. Swiping between
/// them moves the artwork and nothing else, which is what makes the sequence
/// feel deliberate rather than assembled.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({super.key, required this.scene});

  final OnboardingScene scene;

  /// Widest the artwork is allowed to grow. Past this it stops filling the
  /// page and centres instead, so a tablet gets a composed card rather than a
  /// mural with a sentence under it.
  static const double maxWidth = 320;

  /// Deliberately a little wider than tall. A scene with a horizon in it reads
  /// as travel; a square reads as an icon, which is what this replaces.
  static const double aspectRatio = 5 / 4;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? _ScenePalette.dark : _ScenePalette.light;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: palette.sky,
              borderRadius: BorderRadius.circular(AppRadius.sheet + AppSpacing.sm),
              border: Border.all(color: palette.frameBorder),
              boxShadow: [
                BoxShadow(
                  color: palette.frameShadow,
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            // Clipped so a wheel or a pin that runs to the edge is cut by the
            // frame's own radius instead of overhanging it.
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                AppRadius.sheet + AppSpacing.sm - 1,
              ),
              child: CustomPaint(
                painter: _ScenePainter(scene: scene, palette: palette),
                // An empty child still gets the full box from the AspectRatio.
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Every colour the scenes use, resolved once for the current brightness.
///
/// Held as a value object rather than read from the theme inside `paint`: a
/// painter has no `BuildContext`, and threading one in would mean rebuilding
/// the artwork on every inherited-widget change rather than only when the
/// brightness actually flips.
class _ScenePalette {
  const _ScenePalette({
    required this.sky,
    required this.frameBorder,
    required this.frameShadow,
    required this.land,
    required this.landAlt,
    required this.hill,
    required this.hillFar,
    required this.road,
    required this.roadEdge,
    required this.route,
    required this.routeSpent,
    required this.pickup,
    required this.destination,
    required this.carBody,
    required this.carRoof,
    required this.glass,
    required this.tyre,
    required this.rim,
    required this.card,
    required this.cardBorder,
    required this.cardLine,
    required this.chip,
    required this.chipChosen,
    required this.sun,
    required this.accent,
    required this.white,
  });

  final LinearGradient sky;
  final Color frameBorder;
  final Color frameShadow;
  final Color land;
  final Color landAlt;
  final Color hill;
  final Color hillFar;
  final Color road;
  final Color roadEdge;
  final Color route;
  final Color routeSpent;
  final Color pickup;
  final Color destination;
  final Color carBody;
  final Color carRoof;
  final Color glass;
  final Color tyre;
  final Color rim;
  final Color card;
  final Color cardBorder;
  final Color cardLine;
  final Color chip;
  final Color chipChosen;
  final Color sun;
  final Color accent;
  final Color white;

  static const _ScenePalette light = _ScenePalette(
    sky: AppColors.heroBannerGradientLight,
    frameBorder: AppColors.brand200,
    frameShadow: Color(0x1A0E2755),
    land: Color(0xFFE7EFFB),
    landAlt: Color(0xFFD8E6F8),
    hill: AppColors.brand300,
    hillFar: AppColors.brand200,
    road: Color(0xFFC8D7EE),
    roadEdge: Color(0xFFB4C8E6),
    route: AppColors.brand600,
    routeSpent: AppColors.brand200,
    pickup: AppColors.pickupPin,
    destination: AppColors.destinationPin,
    carBody: AppColors.brand700,
    carRoof: AppColors.brand600,
    glass: Color(0xFFDCE9FC),
    tyre: Color(0xFF1B2740),
    rim: Color(0xFFE8EFFA),
    card: Color(0xFFFFFFFF),
    cardBorder: AppColors.brand200,
    cardLine: Color(0xFFCBD8EC),
    chip: Color(0xFFFFFFFF),
    chipChosen: AppColors.brand600,
    sun: AppColors.goldHighlight,
    accent: AppColors.accentAmber,
    white: Color(0xFFFFFFFF),
  );

  static const _ScenePalette dark = _ScenePalette(
    sky: AppColors.heroBannerGradientDark,
    frameBorder: Color(0xFF2C436E),
    frameShadow: Color(0x66000000),
    land: Color(0xFF1B2B49),
    landAlt: Color(0xFF223457),
    hill: Color(0xFF2B4573),
    hillFar: Color(0xFF223961),
    road: Color(0xFF2A3E64),
    roadEdge: Color(0xFF35507F),
    route: AppColors.brand400,
    routeSpent: Color(0xFF34507F),
    pickup: Color(0xFF34D399),
    destination: Color(0xFFFF6B6B),
    carBody: AppColors.brand400,
    carRoof: AppColors.brand300,
    glass: Color(0xFF16233C),
    tyre: Color(0xFF0C1322),
    rim: Color(0xFF6E8CC4),
    card: Color(0xFF1B2740),
    cardBorder: Color(0xFF34507F),
    cardLine: Color(0xFF3C5886),
    chip: Color(0xFF1B2740),
    chipChosen: AppColors.brand400,
    sun: AppColors.goldHighlight,
    accent: AppColors.accentAmber,
    white: Color(0xFFF1F5FC),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({required this.scene, required this.palette});

  final OnboardingScene scene;
  final _ScenePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    switch (scene) {
      case OnboardingScene.planRoute:
        _paintPlanRoute(canvas, size);
      case OnboardingScene.chooseVehicle:
        _paintChooseVehicle(canvas, size);
      case OnboardingScene.followRide:
        _paintFollowRide(canvas, size);
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.scene != scene || old.palette != palette;

  // --- Scene one: the route -------------------------------------------------

  /// A map seen from above: blocks, two crossing roads, and the trip drawn
  /// across them from a pickup dot to a destination pin.
  void _paintPlanRoute(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // City blocks. Irregular on purpose: a neat grid reads as graph paper.
    const blocks = <Rect>[
      Rect.fromLTWH(0.06, 0.30, 0.20, 0.17),
      Rect.fromLTWH(0.06, 0.52, 0.20, 0.26),
      Rect.fromLTWH(0.33, 0.24, 0.26, 0.15),
      Rect.fromLTWH(0.33, 0.45, 0.17, 0.20),
      Rect.fromLTWH(0.57, 0.46, 0.21, 0.19),
      Rect.fromLTWH(0.34, 0.71, 0.24, 0.16),
      Rect.fromLTWH(0.65, 0.72, 0.22, 0.15),
      Rect.fromLTWH(0.82, 0.33, 0.16, 0.24),
    ];

    final blockPaint = Paint()..color = palette.land;
    final blockAlt = Paint()..color = palette.landAlt;
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(b.left * w, b.top * h, b.width * w, b.height * h),
          Radius.circular(h * 0.035),
        ),
        i.isEven ? blockPaint : blockAlt,
      );
    }

    // The two roads the blocks sit between.
    final roadPaint = Paint()
      ..color = palette.road
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.055;
    canvas.drawLine(Offset(0, h * 0.68), Offset(w, h * 0.68), roadPaint);
    canvas.drawLine(Offset(w * 0.30, 0), Offset(w * 0.30, h), roadPaint);

    // The trip itself: one sweep from the lower left to the upper right.
    final route = Path()
      ..moveTo(w * 0.17, h * 0.84)
      ..cubicTo(w * 0.17, h * 0.60, w * 0.46, h * 0.70, w * 0.52, h * 0.52)
      ..cubicTo(w * 0.58, h * 0.34, w * 0.67, h * 0.34, w * 0.79, h * 0.31);

    // A soft halo first, so the line lifts off the map rather than sitting in
    // it. Two passes is cheaper here than a MaskFilter and looks the same at
    // this stroke width.
    canvas.drawPath(
      route,
      Paint()
        ..color = palette.route.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.075
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      route,
      Paint()
        ..color = palette.route
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.032
        ..strokeCap = StrokeCap.round,
    );
    // Dashes along the centre, the way a navigation app draws direction.
    canvas.drawPath(
      _dash(route, dash: h * 0.045, gap: h * 0.038),
      Paint()
        ..color = palette.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.009
        ..strokeCap = StrokeCap.round,
    );

    _pickupDot(canvas, Offset(w * 0.17, h * 0.84), h * 0.050);
    _destinationPin(canvas, Offset(w * 0.79, h * 0.30), h * 0.150);
  }

  // --- Scene two: the choice ------------------------------------------------

  /// The sedan, and under it three fare options with the middle one taken.
  void _paintChooseVehicle(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _sun(canvas, Offset(w * 0.18, h * 0.18), h * 0.07);
    _hills(canvas, size);

    // The road the car stands on.
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.56, w, h * 0.10),
      Paint()..color = palette.road,
    );
    canvas.drawPath(
      _dash(
        Path()
          ..moveTo(0, h * 0.61)
          ..lineTo(w, h * 0.61),
        dash: w * 0.055,
        gap: w * 0.045,
      ),
      Paint()
        ..color = palette.white.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.008,
    );

    _sedan(
      canvas,
      Rect.fromLTWH(w * 0.16, h * 0.23, w * 0.68, h * 0.37),
      detailed: true,
    );

    // Three fare options. The chosen one is filled and carries a tick, so the
    // page reads as "pick one" without a word of copy.
    const count = 3;
    final chipW = w * 0.235;
    final chipH = h * 0.115;
    final gap = w * 0.045;
    final totalW = chipW * count + gap * (count - 1);
    var x = (w - totalW) / 2;
    final y = h * 0.745;

    for (var i = 0; i < count; i++) {
      final isChosen = i == 1;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, chipW, chipH),
        Radius.circular(chipH * 0.42),
      );

      canvas.drawRRect(
        rect,
        Paint()..color = isChosen ? palette.chipChosen : palette.chip,
      );
      if (!isChosen) {
        canvas.drawRRect(
          rect,
          Paint()
            ..color = palette.cardBorder
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }

      if (isChosen) {
        _tick(
          canvas,
          Offset(x + chipW * 0.5, y + chipH * 0.5),
          chipH * 0.26,
          palette.white,
        );
      } else {
        // A stand-in for the fare, not real text: two bars, the shape a price
        // makes. Drawing letterforms here would be a different kind of lie.
        final barW = chipW * 0.46;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              x + (chipW - barW) / 2,
              y + chipH * 0.40,
              barW,
              chipH * 0.14,
            ),
            Radius.circular(chipH * 0.07),
          ),
          Paint()..color = palette.cardLine,
        );
      }

      x += chipW + gap;
    }
  }

  // --- Scene three: the ride ------------------------------------------------

  /// The trip under way: the route part-walked, the car on it, and an update
  /// arriving in a card above.
  void _paintFollowRide(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    _hills(canvas, size);

    final route = Path()
      ..moveTo(w * 0.08, h * 0.80)
      ..cubicTo(w * 0.30, h * 0.80, w * 0.30, h * 0.60, w * 0.52, h * 0.60)
      ..cubicTo(w * 0.74, h * 0.60, w * 0.72, h * 0.44, w * 0.92, h * 0.44);

    // The whole trip, faint.
    canvas.drawPath(
      route,
      Paint()
        ..color = palette.routeSpent
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.030
        ..strokeCap = StrokeCap.round,
    );

    // The part already driven, solid, ending where the car is.
    const progress = 0.56;
    final metric = route.computeMetrics().first;
    final travelled = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
      travelled,
      Paint()
        ..color = palette.route
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.030
        ..strokeCap = StrokeCap.round,
    );

    _pickupDot(canvas, Offset(w * 0.08, h * 0.80), h * 0.040);
    _destinationPin(canvas, Offset(w * 0.92, h * 0.44), h * 0.095);

    // The car, turned to follow the route, and small enough to read as "on"
    // the line rather than parked beside it.
    final at = metric.getTangentForOffset(metric.length * progress);
    if (at != null) {
      final carW = w * 0.30;
      final carH = h * 0.17;
      canvas.save();
      canvas.translate(at.position.dx, at.position.dy - carH * 0.44);
      canvas.rotate(math.atan2(at.vector.dy, at.vector.dx) * 0.55);
      _sedan(
        canvas,
        Rect.fromLTWH(-carW / 2, -carH / 2, carW, carH),
        detailed: false,
      );
      canvas.restore();
    }

    // The update itself, as a notification card.
    _updateCard(
      canvas,
      Rect.fromLTWH(w * 0.09, h * 0.11, w * 0.60, h * 0.21),
    );
  }

  // --- Pieces the scenes share ---------------------------------------------

  /// Two overlapping ridges, for depth behind whatever is in front.
  void _hills(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final far = Path()
      ..moveTo(0, h * 0.58)
      ..quadraticBezierTo(w * 0.22, h * 0.30, w * 0.46, h * 0.56)
      ..quadraticBezierTo(w * 0.62, h * 0.72, w, h * 0.46)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(far, Paint()..color = palette.hillFar);

    final near = Path()
      ..moveTo(0, h * 0.70)
      ..quadraticBezierTo(w * 0.30, h * 0.46, w * 0.58, h * 0.68)
      ..quadraticBezierTo(w * 0.80, h * 0.82, w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(near, Paint()..color = palette.hill);
  }

  void _sun(Canvas canvas, Offset centre, double radius) {
    canvas.drawCircle(
      centre,
      radius * 1.9,
      Paint()..color = palette.sun.withValues(alpha: 0.18),
    );
    canvas.drawCircle(centre, radius, Paint()..color = palette.sun);
  }

  /// A sedan in profile, facing right.
  ///
  /// [detailed] adds the glass, the lamps and the door line. The small copy on
  /// the tracking scene leaves them off: at that size they turn to mud, and a
  /// clean silhouette reads better.
  void _sedan(Canvas canvas, Rect box, {required bool detailed}) {
    final w = box.width;
    final h = box.height;
    double x(double f) => box.left + w * f;
    double y(double f) => box.top + h * f;

    // Contact shadow, so the car sits on the road instead of floating.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(box.center.dx, y(0.99)),
        width: w * 0.92,
        height: h * 0.14,
      ),
      Paint()..color = palette.tyre.withValues(alpha: 0.16),
    );

    // One silhouette for body and cabin together: a two-part outline shows its
    // seams at this scale, and a car is read by its profile anyway.
    final body = Path()
      ..moveTo(x(0.03), y(0.74))
      ..quadraticBezierTo(x(0.02), y(0.56), x(0.14), y(0.52))
      ..lineTo(x(0.27), y(0.47))
      ..quadraticBezierTo(x(0.35), y(0.17), x(0.52), y(0.16))
      ..lineTo(x(0.63), y(0.17))
      ..quadraticBezierTo(x(0.75), y(0.20), x(0.81), y(0.47))
      ..lineTo(x(0.93), y(0.52))
      ..quadraticBezierTo(x(0.99), y(0.56), x(0.97), y(0.74))
      ..close();

    canvas.drawPath(body, Paint()..color = palette.carBody);

    // A lighter sweep along the roof, which is what makes it look like a
    // painted panel rather than a cut-out.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawPath(
      Path()
        ..moveTo(x(0.20), y(0.16))
        ..quadraticBezierTo(x(0.52), y(0.02), x(0.84), y(0.30))
        ..lineTo(x(0.84), y(0.16))
        ..close(),
      Paint()..color = palette.carRoof,
    );
    canvas.restore();

    if (detailed) {
      final glass = Paint()..color = palette.glass;
      // Windscreen.
      canvas.drawPath(
        Path()
          ..moveTo(x(0.31), y(0.45))
          ..quadraticBezierTo(x(0.38), y(0.24), x(0.50), y(0.23))
          ..lineTo(x(0.50), y(0.45))
          ..close(),
        glass,
      );
      // Rear window.
      canvas.drawPath(
        Path()
          ..moveTo(x(0.54), y(0.23))
          ..quadraticBezierTo(x(0.66), y(0.25), x(0.71), y(0.45))
          ..lineTo(x(0.54), y(0.45))
          ..close(),
        glass,
      );
      // Door shut line.
      canvas.drawLine(
        Offset(x(0.52), y(0.47)),
        Offset(x(0.52), y(0.70)),
        Paint()
          ..color = palette.glass.withValues(alpha: 0.45)
          ..strokeWidth = math.max(1, h * 0.015),
      );
      // Headlamp and tail lamp.
      canvas.drawCircle(
        Offset(x(0.065), y(0.615)),
        h * 0.045,
        Paint()..color = palette.sun,
      );
      canvas.drawCircle(
        Offset(x(0.945), y(0.615)),
        h * 0.040,
        Paint()..color = palette.destination,
      );
    }

    // Wheels, sized so they meet the road the body is drawn against.
    for (final cx in [x(0.27), x(0.74)]) {
      final centre = Offset(cx, y(0.80));
      canvas.drawCircle(centre, h * 0.195, Paint()..color = palette.tyre);
      canvas.drawCircle(centre, h * 0.082, Paint()..color = palette.rim);
    }
  }

  /// The pickup: a ringed dot, as a map marks where you are.
  void _pickupDot(Canvas canvas, Offset centre, double radius) {
    canvas.drawCircle(
      centre,
      radius * 2.1,
      Paint()..color = palette.pickup.withValues(alpha: 0.22),
    );
    canvas.drawCircle(centre, radius * 1.25, Paint()..color = palette.white);
    canvas.drawCircle(centre, radius * 0.82, Paint()..color = palette.pickup);
  }

  /// The destination: a teardrop pin, point on the spot it names.
  void _destinationPin(Canvas canvas, Offset tip, double height) {
    final r = height * 0.40;
    final centre = Offset(tip.dx, tip.dy - height * 0.62);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(tip.dx, tip.dy + height * 0.06),
        width: r * 1.5,
        height: r * 0.5,
      ),
      Paint()..color = palette.tyre.withValues(alpha: 0.18),
    );

    // The tail, drawn as a wedge from the circle down to the tip so the join
    // needs no second fill to hide it.
    final pin = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        centre.dx - r * 0.92,
        centre.dy + r * 0.55,
        centre.dx - r * 0.72,
        centre.dy,
      )
      ..arcToPoint(
        Offset(centre.dx + r * 0.72, centre.dy),
        radius: Radius.circular(r),
        clockwise: true,
      )
      ..quadraticBezierTo(
        centre.dx + r * 0.92,
        centre.dy + r * 0.55,
        tip.dx,
        tip.dy,
      )
      ..close();

    canvas.drawPath(pin, Paint()..color = palette.destination);
    canvas.drawCircle(centre, r * 0.36, Paint()..color = palette.white);
  }

  /// The arriving update: a card with a dot and two lines of stand-in text.
  void _updateCard(Canvas canvas, Rect box) {
    final rect = RRect.fromRectAndRadius(
      box,
      Radius.circular(box.height * 0.30),
    );

    canvas.drawRRect(
      rect.shift(const Offset(0, 4)),
      Paint()..color = palette.frameShadow,
    );
    canvas.drawRRect(rect, Paint()..color = palette.card);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = palette.cardBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // The status dot, in the brand's own "on its way" colour.
    final dotR = box.height * 0.20;
    final dotC = Offset(box.left + box.width * 0.145, box.center.dy);
    canvas.drawCircle(
      dotC,
      dotR * 1.75,
      Paint()..color = palette.route.withValues(alpha: 0.16),
    );
    canvas.drawCircle(dotC, dotR, Paint()..color = palette.route);

    // Two bars standing in for the message. Lengths differ so it reads as a
    // heading over a line of detail.
    final textLeft = box.left + box.width * 0.30;
    final barH = box.height * 0.135;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(textLeft, box.top + box.height * 0.28, box.width * 0.56, barH),
        Radius.circular(barH / 2),
      ),
      Paint()..color = palette.route.withValues(alpha: 0.55),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(textLeft, box.top + box.height * 0.555, box.width * 0.38, barH),
        Radius.circular(barH / 2),
      ),
      Paint()..color = palette.cardLine,
    );
  }

  void _tick(Canvas canvas, Offset centre, double size, Color colour) {
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx - size, centre.dy)
        ..lineTo(centre.dx - size * 0.25, centre.dy + size * 0.70)
        ..lineTo(centre.dx + size, centre.dy - size * 0.62),
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, size * 0.42)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// [source] broken into dashes, for the centre line of a road or a route.
  Path _dash(Path source, {required double dash, required double gap}) {
    final out = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dash, metric.length);
        out.addPath(metric.extractPath(distance, end), Offset.zero);
        distance = end + gap;
      }
    }
    return out;
  }
}
