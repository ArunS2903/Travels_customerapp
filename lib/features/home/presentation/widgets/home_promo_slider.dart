import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// What a promo slide shows.
enum _PromoScene { outstation, airport, safety }

/// One banner: a line of copy over a drawn scene.
class _PromoSlide {
  const _PromoSlide({
    required this.scene,
    required this.title,
    required this.body,
    required this.gradient,
  });

  final _PromoScene scene;
  final String title;
  final String body;
  final LinearGradient gradient;
}

/// The promotional carousel on the home screen.
///
/// It advertises what the business does rather than anything a customer has to
/// act on, so it is deliberately inert: tapping a slide does nothing and no
/// booking state passes through here. That is the point - the banner can be
/// reordered or removed without touching the booking flow underneath it.
///
/// Scenes are drawn rather than photographed, for the same reasons as the
/// first-run tour: the home screen is rendered before any image request could
/// have returned, the artwork stays sharp on every handset without shipping
/// several densities of bitmap, and it is painted from the brand ramp so it
/// cannot drift away from the theme.
class HomePromoSlider extends StatefulWidget {
  const HomePromoSlider({super.key});

  /// How long a slide rests before the next one slides in.
  static const Duration interval = Duration(seconds: 4);

  /// The slide transition itself.
  static const Duration transition = Duration(milliseconds: 620);

  @override
  State<HomePromoSlider> createState() => _HomePromoSliderState();
}

class _HomePromoSliderState extends State<HomePromoSlider> {
  static const _slides = <_PromoSlide>[
    _PromoSlide(
      scene: _PromoScene.outstation,
      title: 'Outstation trips',
      body: 'Hill stations, temples and weekend getaways, at a fixed daily rate.',
      gradient: LinearGradient(
        colors: [AppColors.brand800, AppColors.brand500],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    _PromoSlide(
      scene: _PromoScene.airport,
      title: 'Airport transfers',
      body: 'Booked ahead and tracked, so nobody waits at the kerb.',
      gradient: LinearGradient(
        colors: [AppColors.brand900, AppColors.brand600],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    _PromoSlide(
      scene: _PromoScene.safety,
      title: 'Drivers you can place',
      body: 'Every driver verified, every vehicle checked before it goes out.',
      gradient: LinearGradient(
        colors: [Color(0xFF0E5132), AppColors.success],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
  ];

  /// The carousel runs on a page index that only ever grows, and the slide is
  /// `index % length`. That is what makes the loop seamless: reaching the last
  /// slide and starting again is one more forward page, not a rewind that
  /// sweeps the whole strip backwards under the customer's thumb.
  // A multiple of the slide count, so the carousel opens on the first slide:
  // any other starting number lands mid-strip, because the visible slide is
  // that index modulo the slide count.
  static final int _initialPage = _slides.length * 3000;

  late final PageController _controller;
  Timer? _ticker;
  int _page = _initialPage;

  /// Set while a finger is down. The timer keeps running, but it will not
  /// animate underneath someone who is in the middle of a swipe.
  bool _isHeld = false;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: _initialPage);
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(HomePromoSlider.interval, (_) {
      if (!mounted || _isHeld || !_controller.hasClients) return;
      _controller.nextPage(
        duration: HomePromoSlider.transition,
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = _page % _slides.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Responsive, but bounded: a banner that scaled freely would be a
        // stripe on a small phone and half the screen on a tablet.
        final height = (constraints.maxWidth * 0.42).clamp(132.0, 176.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: height,
              child: Listener(
                onPointerDown: (_) => _isHeld = true,
                onPointerUp: (_) => _isHeld = false,
                onPointerCancel: (_) => _isHeld = false,
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (value) => setState(() => _page = value),
                  itemBuilder: (context, index) {
                    final slide = _slides[index % _slides.length];
                    return _PromoCard(slide: slide, height: height);
                  },
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (index) {
                final isActive = index == active;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: isActive ? 20 : 6,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.brand
                        : theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }
}

/// One slide: copy on the left, drawn scene filling the right.
class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.slide, required this.height});

  final _PromoSlide slide;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      // The gap belongs to the card, not the PageView, so neighbouring slides
      // show a sliver of themselves at the edges as the strip moves.
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: slide.gradient,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          boxShadow: [
            BoxShadow(
              color: AppColors.brand900.withValues(alpha: 0.18),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The artwork sits on the right and is allowed to bleed off the
              // edges; the clip keeps it inside the card's corners.
              Positioned(
                right: -height * 0.06,
                top: 0,
                bottom: 0,
                width: height * 1.12,
                child: CustomPaint(
                  painter: _PromoScenePainter(scene: slide.scene),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                ),
                child: SizedBox(
                  // Copy keeps to the left of the art. Without the cap a long
                  // line would run under the vehicle and stop being readable.
                  width: (height * 1.18).clamp(140.0, 188.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slide.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        slide.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          height: 1.35,
                        ),
                      ),
                    ],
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

/// Draws the scene behind one slide.
class _PromoScenePainter extends CustomPainter {
  const _PromoScenePainter({required this.scene});

  final _PromoScene scene;

  // Drawn in white at low opacity rather than in colour: it keeps every scene
  // legible over whichever gradient its slide carries, and means a new slide
  // needs a gradient and nothing else.
  Paint _wash(double alpha) =>
      Paint()..color = Colors.white.withValues(alpha: alpha);

  @override
  void paint(Canvas canvas, Size size) {
    switch (scene) {
      case _PromoScene.outstation:
        _outstation(canvas, size);
      case _PromoScene.airport:
        _airport(canvas, size);
      case _PromoScene.safety:
        _safety(canvas, size);
    }
  }

  @override
  bool shouldRepaint(_PromoScenePainter old) => old.scene != scene;

  /// Ridges, a road winding back into them, and a car coming down it.
  void _outstation(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawCircle(Offset(w * 0.70, h * 0.24), h * 0.11, _wash(0.22));

    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.62)
        ..quadraticBezierTo(w * 0.26, h * 0.26, w * 0.52, h * 0.60)
        ..quadraticBezierTo(w * 0.74, h * 0.84, w, h * 0.50)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      _wash(0.13),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * 0.78)
        ..quadraticBezierTo(w * 0.34, h * 0.50, w * 0.62, h * 0.76)
        ..quadraticBezierTo(w * 0.82, h * 0.92, w, h * 0.74)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      _wash(0.20),
    );

    // The road, narrowing as it goes away from the viewer.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.18, h)
        ..quadraticBezierTo(w * 0.40, h * 0.86, w * 0.52, h * 0.80)
        ..lineTo(w * 0.60, h * 0.82)
        ..quadraticBezierTo(w * 0.52, h * 0.92, w * 0.56, h)
        ..close(),
      _wash(0.30),
    );

    _car(canvas, Rect.fromLTWH(w * 0.22, h * 0.64, w * 0.56, h * 0.28));
  }

  /// An aircraft climbing away over the runway.
  void _airport(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    for (final c in [
      [0.26, 0.26, 0.085],
      [0.44, 0.17, 0.060],
      [0.78, 0.33, 0.070],
    ]) {
      canvas.drawCircle(
        Offset(w * c[0], h * c[1]),
        h * c[2],
        _wash(0.16),
      );
    }

    // Terminal and runway.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.08, h * 0.70, w * 0.84, h * 0.10),
        Radius.circular(h * 0.03),
      ),
      _wash(0.18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.86, w * 0.72, h * 0.055),
        Radius.circular(h * 0.03),
      ),
      _wash(0.26),
    );

    // The aeroplane, nose up and banking away to the right.
    canvas.save();
    canvas.translate(w * 0.54, h * 0.42);
    canvas.rotate(-0.38);

    final span = w * 0.46;
    // Fuselage.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: span, height: span * 0.17),
        Radius.circular(span * 0.09),
      ),
      _wash(0.95),
    );
    // Main wing and tailplane, as swept triangles.
    canvas.drawPath(
      Path()
        ..moveTo(-span * 0.04, 0)
        ..lineTo(-span * 0.30, -span * 0.34)
        ..lineTo(span * 0.06, -span * 0.03)
        ..close(),
      _wash(0.82),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-span * 0.04, 0)
        ..lineTo(-span * 0.26, span * 0.30)
        ..lineTo(span * 0.06, span * 0.03)
        ..close(),
      _wash(0.62),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-span * 0.40, 0)
        ..lineTo(-span * 0.52, -span * 0.19)
        ..lineTo(-span * 0.34, -span * 0.02)
        ..close(),
      _wash(0.82),
    );
    canvas.restore();

    // Vapour trail, fading as it falls behind.
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * (0.30 - i * 0.07), h * (0.56 + i * 0.05)),
        h * (0.030 - i * 0.006),
        _wash(0.26 - i * 0.07),
      );
    }
  }

  /// A shield with a tick, over the car it vouches for.
  void _safety(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final cx = w * 0.56;
    final cy = h * 0.42;
    final r = h * 0.30;

    canvas.drawCircle(Offset(cx, cy), r * 1.52, _wash(0.12));

    // Shield: square shoulders, drawn down to a point.
    final shield = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r * 0.80, cy - r * 0.62)
      ..quadraticBezierTo(cx + r * 0.80, cy + r * 0.34, cx, cy + r)
      ..quadraticBezierTo(cx - r * 0.80, cy + r * 0.34, cx - r * 0.80, cy - r * 0.62)
      ..close();
    canvas.drawPath(shield, _wash(0.92));

    // The tick, cut in the gradient's own colour by clearing back to it.
    canvas.drawPath(
      Path()
        ..moveTo(cx - r * 0.34, cy - r * 0.04)
        ..lineTo(cx - r * 0.08, cy + r * 0.26)
        ..lineTo(cx + r * 0.38, cy - r * 0.34),
      Paint()
        ..color = const Color(0xFF0E5132)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.5, r * 0.17)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    _car(canvas, Rect.fromLTWH(w * 0.30, h * 0.72, w * 0.46, h * 0.22));
  }

  /// A small car in profile, used wherever a scene needs one.
  void _car(Canvas canvas, Rect box) {
    final w = box.width;
    final h = box.height;
    double x(double f) => box.left + w * f;
    double y(double f) => box.top + h * f;

    canvas.drawPath(
      Path()
        ..moveTo(x(0.04), y(0.72))
        ..quadraticBezierTo(x(0.03), y(0.50), x(0.16), y(0.46))
        ..lineTo(x(0.29), y(0.40))
        ..quadraticBezierTo(x(0.38), y(0.06), x(0.55), y(0.08))
        ..lineTo(x(0.65), y(0.10))
        ..quadraticBezierTo(x(0.77), y(0.14), x(0.82), y(0.44))
        ..lineTo(x(0.93), y(0.49))
        ..quadraticBezierTo(x(0.98), y(0.52), x(0.96), y(0.72))
        ..close(),
      _wash(0.95),
    );

    // A window, punched through to whatever gradient the slide carries.
    canvas.drawPath(
      Path()
        ..moveTo(x(0.34), y(0.38))
        ..quadraticBezierTo(x(0.41), y(0.17), x(0.54), y(0.16))
        ..lineTo(x(0.70), y(0.19))
        ..quadraticBezierTo(x(0.74), y(0.28), x(0.76), y(0.40))
        ..close(),
      // Tinted glass rather than a hole. Cutting through with `dstOut` would
      // need its own layer: without one it erases the slide's gradient too,
      // not merely the car panel drawn over it.
      Paint()..color = const Color(0xFF14264A).withValues(alpha: 0.42),
    );

    // Wheels last, and dark. Against a white body they are the thing that
    // reads as a car at this size; a lighter tone vanishes into the panel.
    for (final cx in [x(0.28), x(0.74)]) {
      canvas.drawCircle(
        Offset(cx, y(0.78)),
        h * 0.23,
        Paint()..color = const Color(0xFF14264A).withValues(alpha: 0.78),
      );
      canvas.drawCircle(Offset(cx, y(0.78)), h * 0.09, _wash(0.80));
    }
  }
}
