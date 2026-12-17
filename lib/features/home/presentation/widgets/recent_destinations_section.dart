import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/place.dart';

/// Destinations from the customer's recent bookings.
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history_rounded, size: 19, color: appColors.homeNavy),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Recent Destinations',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: appColors.homeNavy,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
            InkWell(
              onTap: onSearchDestination,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  'Search',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: appColors.homeBlue,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final place in recents.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _DestinationTile(place: place, onTap: () => onSelect(place)),
          ),
      ],
    );
  }
}

class _DestinationTile extends StatelessWidget {
  const _DestinationTile({required this.place, required this.onTap});

  final Place place;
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
              const Icon(Icons.place_outlined),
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
