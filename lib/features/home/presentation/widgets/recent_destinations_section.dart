import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/place.dart';

/// Recent Destinations card matching the visual layout: rounded header card
/// with "View All ->" and inner destination tiles with scenic thumbnails.
class RecentDestinationsSection extends StatelessWidget {
  const RecentDestinationsSection({
    super.key,
    required this.recents,
    required this.onSelect,
    required this.onSearchDestination,
  });

  final List<Place> recents;
  final ValueChanged<Place> onSelect;
  final VoidCallback onSearchDestination;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_rounded,
                size: 18,
                color: appColors.accentPink,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Recent Destinations',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              InkWell(
                onTap: onSearchDestination,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View All',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: appColors.accentPink,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: appColors.accentPink,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (recents.isEmpty)
            _DestinationPromptTile(onTap: onSearchDestination)
          else
            Column(
              children: [
                for (var i = 0; i < recents.take(3).length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  _DestinationTile(
                    place: recents[i],
                    index: i,
                    onTap: () => onSelect(recents[i]),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _DestinationTile extends StatelessWidget {
  const _DestinationTile({
    required this.place,
    required this.index,
    required this.onTap,
  });

  final Place place;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md + 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md + 2),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Row(
            children: [
              _DestinationThumbnail(seed: index),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.shortAddress,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (place.addressDetail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        place.addressDetail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DestinationPromptTile extends StatelessWidget {
  const _DestinationPromptTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md + 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md + 2),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Row(
            children: [
              const _DestinationThumbnail(seed: 0),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Where are you heading?',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Tap to search a drop location or landmark',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 32,
                width: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Scenic destination miniature artwork so every recent destination row looks
/// crisp without relying on external image URLs.
class _DestinationThumbnail extends StatelessWidget {
  const _DestinationThumbnail({required this.seed});

  final int seed;

  @override
  Widget build(BuildContext context) {
    const palettes = <List<Color>>[
      [Color(0xFF0EA5E9), Color(0xFFEC4899), Color(0xFFF59E0B)],
      [Color(0xFF6366F1), Color(0xFFA855F7), Color(0xFFF43F5E)],
      [Color(0xFF10B981), Color(0xFF0EA5E9), Color(0xFF6366F1)],
    ];
    final colors = palettes[seed % palettes.length];

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 58,
        height: 44,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
            // Stylized temple / skyline silhouette at bottom
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 22,
              child: CustomPaint(painter: _SkylinePainter()),
            ),
            Positioned(
              right: 8,
              top: 7,
              child: Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(
                  color: AppColors.goldHighlight.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = const Color(0xFF1D1528).withValues(alpha: 0.72);

    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.55)
      ..lineTo(w * 0.16, h * 0.55)
      ..lineTo(w * 0.22, h * 0.20)
      ..lineTo(w * 0.28, h * 0.55)
      ..lineTo(w * 0.42, h * 0.55)
      ..lineTo(w * 0.48, h * 0.10)
      ..lineTo(w * 0.54, h * 0.55)
      ..lineTo(w * 0.68, h * 0.55)
      ..lineTo(w * 0.74, h * 0.28)
      ..lineTo(w * 0.80, h * 0.55)
      ..lineTo(w, h * 0.55)
      ..lineTo(w, h)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
