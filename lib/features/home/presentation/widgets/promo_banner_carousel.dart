import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

class _PromoSlide {
  const _PromoSlide({
    required this.lineOne,
    required this.lineTwo,
    required this.subtitle,
    required this.ctaLabel,
  });

  final String lineOne;
  final String lineTwo;
  final String subtitle;
  final String ctaLabel;
}

/// Swipeable promo banner carousel with city highway backdrop, white sedan
/// graphic, and indicator dots.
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
      lineOne: 'Travel Smart',
      lineTwo: 'with PP Travels',
      subtitle: 'Comfort \u2022 Safety \u2022 On Time',
      ctaLabel: 'Book Now',
    ),
    _PromoSlide(
      lineOne: 'Outstation Trips',
      lineTwo: 'Made Simple',
      subtitle: 'Transparent Daily Rates',
      ctaLabel: 'View Fleet',
    ),
    _PromoSlide(
      lineOne: 'Verified Drivers',
      lineTwo: '& Clean Cars',
      subtitle: '24/7 Support \u2022 Safe Rides',
      ctaLabel: 'Book Now',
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
          height: 152,
          child: PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _activeIndex = index),
            itemBuilder: (context, index) {
              return _BannerCard(
                slide: _slides[index],
                gradient: appColors.heroBannerGradient,
                onTapCta: widget.onExplore,
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_slides.length, (index) {
            final isActive = index == _activeIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              height: 5,
              width: isActive ? 18 : 6,
              decoration: BoxDecoration(
                color: isActive
                    ? appColors.homeBlue
                    : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.28),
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
    final appColors = context.appColors;
    final isDark = theme.brightness == Brightness.dark;
    final headlineColor = isDark ? Colors.white : AppColors.homeNavy;
    final subtitleColor = isDark
        ? Colors.white.withValues(alpha: 0.85)
        : AppColors.homeNavy.withValues(alpha: 0.82);

    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFD2E2F6),
        ),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle city skyline + highway horizon backdrop.
          Positioned.fill(
            child: CustomPaint(
              painter: PromoHighwayBackdropPainter(isDark: isDark),
            ),
          ),

          // Sedan illustration on the right.
          const Positioned(
            right: 8,
            bottom: 10,
            width: 164,
            height: 92,
            child: PromoSedanIllustration(),
          ),

          // Left copy + Book Now pill.
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 154, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.lineOne,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: headlineColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    height: 1.12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  slide.lineTwo,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: headlineColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    height: 1.15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Text(
                  slide.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: subtitleColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Material(
                  color: isDark ? appColors.homeBlue : AppColors.homeNavy,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: InkWell(
                    onTap: onTapCta,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            slide.ctaLabel,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: Colors.white,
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

/// Shared highway + city skyline backdrop for promo banners on Home and My Bookings.
class PromoHighwayBackdropPainter extends CustomPainter {
  const PromoHighwayBackdropPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final skylinePaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFF93B3DC).withValues(alpha: 0.35);

    final skyline = Path()
      ..moveTo(w * 0.42, h * 0.62)
      ..lineTo(w * 0.46, h * 0.40)
      ..lineTo(w * 0.51, h * 0.40)
      ..lineTo(w * 0.51, h * 0.25)
      ..lineTo(w * 0.57, h * 0.25)
      ..lineTo(w * 0.57, h * 0.44)
      ..lineTo(w * 0.62, h * 0.44)
      ..lineTo(w * 0.62, h * 0.16)
      ..lineTo(w * 0.69, h * 0.16)
      ..lineTo(w * 0.69, h * 0.36)
      ..lineTo(w * 0.74, h * 0.36)
      ..lineTo(w * 0.74, h * 0.20)
      ..lineTo(w * 0.81, h * 0.20)
      ..lineTo(w * 0.81, h * 0.42)
      ..lineTo(w * 0.86, h * 0.42)
      ..lineTo(w * 0.86, h * 0.27)
      ..lineTo(w * 0.93, h * 0.27)
      ..lineTo(w * 0.93, h * 0.46)
      ..lineTo(w, h * 0.46)
      ..lineTo(w, h * 0.62)
      ..close();
    canvas.drawPath(skyline, skylinePaint);

    final roadPaint = Paint()
      ..shader = LinearGradient(
        colors: isDark
            ? [const Color(0xFF1D293D), const Color(0xFF111827)]
            : [const Color(0xFF7B8CA3), const Color(0xFF475569)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, h * 0.62, w, h * 0.38));

    final road = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.45, h * 0.62, w, h * 0.60)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(road, roadPaint);

    final lanePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.28, h * 0.90),
      Offset(w * 0.40, h * 0.85),
      lanePaint,
    );
    canvas.drawLine(
      Offset(w * 0.48, h * 0.82),
      Offset(w * 0.58, h * 0.78),
      lanePaint,
    );
  }

  @override
  bool shouldRepaint(covariant PromoHighwayBackdropPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

/// Crisp vector-painted white 3/4-angle sedan car shared by Home and My Bookings banners.
class PromoSedanIllustration extends StatelessWidget {
  const PromoSedanIllustration({super.key});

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

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.40)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.06, h * 0.77, w * 0.88, h * 0.16),
      shadowPaint,
    );

    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFFFFF), Color(0xFFE4E8F0)],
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

    final highlightPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(w * 0.47, h * 0.50),
      Offset(w * 0.89, h * 0.44),
      highlightPaint,
    );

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

    final grillePaint = Paint()..color = const Color(0xFF1A1D26);
    final grilleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.11, h * 0.55, w * 0.18, h * 0.12),
      const Radius.circular(4),
    );
    canvas.drawRRect(grilleRect, grillePaint);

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
