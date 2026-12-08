import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';

/// Soft sage-green safety banner at the bottom of the home feed.
class SafetyBanner extends StatelessWidget {
  const SafetyBanner({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final safetyColor = appColors.homeSafetyAccent;
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.lg + 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg + 2),
        child: Ink(
          decoration: BoxDecoration(
            gradient: appColors.safetyBannerGradient,
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            border: Border.all(
              color: safetyColor.withValues(alpha: isDark ? 0.32 : 0.18),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            child: Stack(
              children: [
                // Subtle city silhouette & dashed route on the right.
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: 150,
                  height: 54,
                  child: CustomPaint(
                    painter: _SafetyBackdropPainter(color: safetyColor),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        size: 28,
                        color: safetyColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your Safety is Our Priority',
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: safetyColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Trusted & Secure Travel Service',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: safetyColor.withValues(alpha: 0.88),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.location_on_rounded,
                        size: 24,
                        color: safetyColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SafetyBackdropPainter extends CustomPainter {
  const _SafetyBackdropPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final skylinePaint = Paint()..color = color.withValues(alpha: 0.12);
    final skyline = Path()
      ..moveTo(w * 0.10, h)
      ..lineTo(w * 0.10, h * 0.65)
      ..lineTo(w * 0.22, h * 0.65)
      ..lineTo(w * 0.22, h * 0.35)
      ..lineTo(w * 0.34, h * 0.35)
      ..lineTo(w * 0.34, h * 0.55)
      ..lineTo(w * 0.44, h * 0.55)
      ..lineTo(w * 0.44, h * 0.22)
      ..lineTo(w * 0.58, h * 0.22)
      ..lineTo(w * 0.58, h * 0.60)
      ..lineTo(w * 0.72, h * 0.60)
      ..lineTo(w * 0.72, h * 0.40)
      ..lineTo(w * 0.85, h * 0.40)
      ..lineTo(w * 0.85, h)
      ..close();
    canvas.drawPath(skyline, skylinePaint);
  }

  @override
  bool shouldRepaint(covariant _SafetyBackdropPainter oldDelegate) =>
      oldDelegate.color != color;
}
