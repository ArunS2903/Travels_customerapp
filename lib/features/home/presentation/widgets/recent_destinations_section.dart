import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/place.dart';

/// Recent Destinations section with header ("Recent Destinations" + "Clear All")
/// and destination cards featuring scenic thumbnails and circular chevrons.
class RecentDestinationsSection extends StatelessWidget {
  const RecentDestinationsSection({
    super.key,
    required this.recents,
    required this.onSelect,
    required this.onSearchDestination,
    this.onClearAll,
  });

  final List<Place> recents;
  final ValueChanged<Place> onSelect;
  final VoidCallback onSearchDestination;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.history_rounded,
              size: 19,
              color: appColors.homeNavy,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Recent Destinations',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: appColors.homeNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 15.5,
                ),
              ),
            ),
            InkWell(
              onTap: recents.isNotEmpty && onClearAll != null
                  ? onClearAll
                  : onSearchDestination,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  recents.isNotEmpty && onClearAll != null
                      ? 'Clear All'
                      : 'Search',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: appColors.homeBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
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
    final appColors = context.appColors;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: [
              BoxShadow(
                color: appColors.cardElevationShadow,
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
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
                        color: appColors.homeNavy,
                        fontWeight: FontWeight.w800,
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
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: appColors.homeSoftBlue.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: appColors.homeBlue.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: appColors.homeBlue,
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
    final appColors = context.appColors;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: [
              BoxShadow(
                color: appColors.cardElevationShadow,
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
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
                        color: appColors.homeNavy,
                        fontWeight: FontWeight.w800,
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
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: appColors.homeSoftBlue.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: appColors.homeBlue.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: appColors.homeBlue,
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
      [Color(0xFF38BDF8), Color(0xFFF59E0B), Color(0xFFEA580C)],
      [Color(0xFF60A5FA), Color(0xFF818CF8), Color(0xFF0EA5E9)],
      [Color(0xFF34D399), Color(0xFF0EA5E9), Color(0xFF2563EB)],
    ];
    final colors = palettes[seed % palettes.length];

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 74,
        height: 46,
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
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 24,
              child: CustomPaint(painter: _SkylinePainter()),
            ),
            Positioned(
              right: 9,
              top: 7,
              child: Container(
                height: 8,
                width: 8,
                decoration: BoxDecoration(
                  color: AppColors.goldHighlight.withValues(alpha: 0.95),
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
    final paint = Paint()..color = const Color(0xFF3D2818).withValues(alpha: 0.72);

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
