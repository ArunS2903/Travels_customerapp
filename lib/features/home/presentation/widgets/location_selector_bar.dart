import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/models/place.dart';

/// Current pickup selector bar paired with a circular GPS re-center button,
/// plus a compact drop-location pill whenever a destination is already chosen.
class LocationSelectorBar extends StatelessWidget {
  const LocationSelectorBar({
    super.key,
    required this.pickup,
    required this.destination,
    required this.isLocating,
    required this.onTapPickup,
    required this.onTapLocateMe,
    required this.onTapDestination,
    this.onSwap,
  });

  final Place? pickup;
  final Place? destination;
  final bool isLocating;
  final VoidCallback onTapPickup;
  final VoidCallback onTapLocateMe;
  final VoidCallback onTapDestination;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    final pickupText = isLocating && pickup == null
        ? 'Finding your location...'
        : (pickup?.shortAddress ?? 'Set pickup location');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Material(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: InkWell(
                  onTap: onTapPickup,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 32,
                          width: 32,
                          decoration: BoxDecoration(
                            color: appColors.accentPink.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.location_on_rounded,
                            size: 18,
                            color: appColors.accentPink,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Current Location',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                pickupText,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: theme.colorScheme.surface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: onTapLocateMe,
                customBorder: const CircleBorder(),
                child: Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  alignment: Alignment.center,
                  child: isLocating
                      ? SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: appColors.accentPink,
                          ),
                        )
                      : Icon(
                          Icons.my_location_rounded,
                          size: 22,
                          color: appColors.accentPink,
                        ),
                ),
              ),
            ),
          ],
        ),
        if (destination != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: InkWell(
              onTap: onTapDestination,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.flag_rounded,
                      size: 16,
                      color: appColors.accentPink,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Drop: ${destination!.shortAddress}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (onSwap != null)
                      IconButton(
                        onPressed: onSwap,
                        tooltip: 'Swap pickup and drop',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minHeight: 28,
                          minWidth: 28,
                        ),
                        icon: Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
