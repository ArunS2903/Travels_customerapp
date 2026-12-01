import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class _PromoSlide {
  const _PromoSlide({
    required this.lineOne,
    required this.lineTwoPrefix,
    required this.highlight,
    required this.subtitle,
    required this.ctaLabel,
  });

  final String lineOne;
  final String lineTwoPrefix;
  final String highlight;
  final String subtitle;
  final String ctaLabel;
}

/// Swipeable promo banner carousel with brand gradient, sedan graphic, and
/// indicator dots.
class PromoBannerCarousel extends StatefulWidget {
  const PromoBannerCarousel({
    super.key,
    required this.onExplore,
  });

  final VoidCallback onExplore;

  @override
  State<PromoBannerCarousel> createState() => _PromoBannerCarouselState();
}

class _PromoBannerCarouselState extends State<PromoBannerCarousel> {
  final _controller = PageController();
  int _activeIndex = 0;

  static const _slides = <_PromoSlide>[
    _PromoSlide(
      lineOne: 'Book Your Ride',
      lineTwoPrefix: 'with ',
      highlight: 'Ease!',
      subtitle: 'Travel Safe \u2022 Travel Smart',
      ctaLabel: 'Explore More',
    ),
    _PromoSlide(
      lineOne: 'Outstation Trips',
      lineTwoPrefix: 'Made ',
      highlight: 'Simple!',
      subtitle: 'Transparent Daily Rates',
      ctaLabel: 'View Fleet',
    ),
    _PromoSlide(
      lineOne: 'Verified Drivers',
      lineTwoPrefix: '& Clean ',
      highlight: 'Cars!',
      subtitle: '24/7 Support \u2022 Safe Rides',
      ctaLabel: 'Explore More',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Column(
      children: [
        SizedBox(
          height: 162,
          child: PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _activeIndex = index),
            itemBuilder: (context, index) {
              final slide = _slides[index];
              return _BannerCard(
                slide: slide,
                gradient: appColors.heroBannerGradient,
                onTapCta: widget.onExplore,
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slides.length, (index) {
            final isActive = index == _activeIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 6,
              width: isActive ? 18 : 6,
              decoration: BoxDecoration(
                color: isActive
                    ? appColors.accentPink
                    : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.slide,
    required this.gradient,
    required this.onTapCta,
  });

  final _PromoSlide slide;
  final LinearGradient gradient;
  final VoidCallback onTapCta;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.logoPink.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Decorative sweeping circles on the right.
          Positioned(
            right: -36,
            top: -32,
            child: Container(
              height: 160,
              width: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
          Positioned(
            right: 26,
            bottom: -55,
            child: Container(
              height: 130,
              width: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),

          // Floating pink location pin above the car.
          Positioned(
            right: 76,
            top: 14,
            child: Container(
              height: 28,
              width: 28,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_on_rounded,
                size: 18,
                color: Color(0xFFFF6CA8),
              ),
            ),
          ),

          // Sedan illustration on the right.
          const Positioned(
            right: 12,
            bottom: 12,
            width: 158,
            height: 86,
            child: _SedanIllustration(),
          ),

          // Left copy + CTA pill.
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 155, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.lineOne,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                RichText(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                    children: [
                      TextSpan(text: slide.lineTwoPrefix),
                      TextSpan(
                        text: slide.highlight,
                        style: const TextStyle(color: AppColors.goldHighlight),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  slide.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: InkWell(
                    onTap: onTapCta,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            slide.ctaLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: AppColors.ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Crisp vector-painted white 3/4-angle sedan car for the promo banner.
class _SedanIllustration extends StatelessWidget {
  const _SedanIllustration();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _SedanPainter());
  }
}

class _SedanPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ground shadow.
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.06, h * 0.77, w * 0.88, h * 0.16),
      shadowPaint,
    );

    // Roof and greenhouse silhouette.
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFE4E7EF)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final bodyPath = Path()
      ..moveTo(w * 0.07, h * 0.68)
      ..quadraticBezierTo(w * 0.05, h * 0.50, w * 0.16, h * 0.43)
      ..lineTo(w * 0.33, h * 0.38)
      ..quadraticBezierTo(w * 0.47, h * 0.16, w * 0.65, h * 0.15)
      ..lineTo(w * 0.83, h * 0.19)
      ..quadraticBezierTo(w * 0.94, h * 0.25, w * 0.96, h * 0.45)
      ..lineTo(w * 0.95, h * 0.67)
      ..quadraticBezierTo(w * 0.93, h * 0.75, w * 0.85, h * 0.76)
      ..lineTo(w * 0.14, h * 0.77)
      ..quadraticBezierTo(w * 0.07, h * 0.76, w * 0.07, h * 0.68)
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);

    // Side highlight crease.
    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.47, h * 0.50),
      Offset(w * 0.89, h * 0.44),
      highlightPaint,
    );

    // Windshield & side windows.
    final glassPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1F2433), Color(0xFF3A435C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(w * 0.30, h * 0.18, w * 0.58, h * 0.26));

    final windshield = Path()
      ..moveTo(w * 0.34, h * 0.38)
      ..lineTo(w * 0.47, h * 0.21)
      ..lineTo(w * 0.67, h * 0.20)
      ..lineTo(w * 0.57, h * 0.39)
      ..close();
    canvas.drawPath(windshield, glassPaint);

    final sideWindow = Path()
      ..moveTo(w * 0.61, h * 0.39)
      ..lineTo(w * 0.70, h * 0.21)
      ..lineTo(w * 0.84, h * 0.23)
      ..lineTo(w * 0.88, h * 0.37)
      ..close();
    canvas.drawPath(sideWindow, glassPaint);

    // Front grille.
    final grillePaint = Paint()..color = const Color(0xFF1A1D26);
    final grilleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.11, h * 0.55, w * 0.18, h * 0.12),
      const Radius.circular(4),
    );
    canvas.drawRRect(grilleRect, grillePaint);

    // Headlights.
    final headlightPaint = Paint()..color = const Color(0xFFEAF3FF);
    final leftLight = Path()
      ..moveTo(w * 0.08, h * 0.50)
      ..lineTo(w * 0.15, h * 0.49)
      ..lineTo(w * 0.14, h * 0.54)
      ..lineTo(w * 0.08, h * 0.54)
      ..close();
    canvas.drawPath(leftLight, headlightPaint);

    final rightLight = Path()
      ..moveTo(w * 0.31, h * 0.49)
      ..lineTo(w * 0.42, h * 0.47)
      ..lineTo(w * 0.40, h * 0.54)
      ..lineTo(w * 0.31, h * 0.54)
      ..close();
    canvas.drawPath(rightLight, headlightPaint);

    // Wheels (front & rear).
    _drawWheel(canvas, Offset(w * 0.55, h * 0.73), w * 0.095);
    _drawWheel(canvas, Offset(w * 0.85, h * 0.66), w * 0.075);
  }

  void _drawWheel(Canvas canvas, Offset center, double radius) {
    final tirePaint = Paint()..color = const Color(0xFF15171F);
    final rimPaint = Paint()..color = const Color(0xFFD5DAE6);
    final hubPaint = Paint()..color = const Color(0xFF535B70);

    canvas.drawCircle(center, radius, tirePaint);
    canvas.drawCircle(center, radius * 0.62, rimPaint);
    canvas.drawCircle(center, radius * 0.24, hubPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
