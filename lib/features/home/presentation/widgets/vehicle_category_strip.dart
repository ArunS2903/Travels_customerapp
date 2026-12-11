import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_network_image.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../vehicle_selection/models/vehicle_estimate.dart';
import '../../../vehicle_selection/providers/vehicle_providers.dart';

/// Icon for a category, keyed off the admin-set `iconName` or the code.
IconData vehicleIconFor(VehicleType vehicle) {
  final key = '${vehicle.iconName ?? ''} ${vehicle.code} ${vehicle.name}'
      .toLowerCase();

  if (key.contains('mini') || key.contains('hatch')) {
    return Icons.directions_car_rounded;
  }
  if (key.contains('sedan') || key.contains('saloon')) {
    return Icons.local_taxi_rounded;
  }
  if (key.contains('suv') || key.contains('innova') || key.contains('xl')) {
    return Icons.directions_car_filled_rounded;
  }
  if (key.contains('premium') || key.contains('lux')) return Icons.star_rounded;
  if (key.contains('auto') || key.contains('rick')) {
    return Icons.electric_rickshaw_rounded;
  }
  if (key.contains('bike') || key.contains('moto')) {
    return Icons.two_wheeler_rounded;
  }
  if (key.contains('van') || key.contains('tempo') || key.contains('bus')) {
    return Icons.airport_shuttle_rounded;
  }
  return Icons.directions_car_filled_rounded;
}

/// Home screen "Available Vehicles" showcase card: header with "View All ->"
/// pill button and horizontal strip of vehicle categories from the backend.
class VehicleCategoryStrip extends ConsumerWidget {
  const VehicleCategoryStrip({
    super.key,
    this.showHeader = true,
    this.onTapViewAll,
    this.onTapVehicle,
  });

  final bool showHeader;
  final VoidCallback? onTapViewAll;
  final ValueChanged<VehicleType>? onTapVehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final vehiclesState = ref.watch(vehicleTypesProvider);

    final strip = SizedBox(
      height: 102,
      child: vehiclesState.when(
        loading: () => ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: 4,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, __) => const _CategorySkeleton(),
        ),
        error: (error, _) => ErrorView(
          error: error,
          compact: true,
          onRetry: () => ref.invalidate(vehicleTypesProvider),
        ),
        data: (vehicles) {
          if (vehicles.isEmpty) {
            return Center(
              child: Text(
                'No vehicle categories are available right now.',
                style: theme.textTheme.bodySmall,
              ),
            );
          }

          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vehicles.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final vehicle = vehicles[index];
              return _CategoryCard(
                vehicle: vehicle,
                onTap: onTapVehicle == null
                    ? null
                    : () => onTapVehicle!(vehicle),
              );
            },
          );
        },
      ),
    );

    if (!showHeader) return strip;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.directions_car_filled_rounded,
                size: 24,
                color: appColors.homeNavy,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Available Vehicles',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: appColors.homeNavy,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'Choose from our wide range of vehicles',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 11.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: InkWell(
                  onTap: onTapViewAll,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: appColors.homeNavy.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View All',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: appColors.homeNavy,
                            fontWeight: FontWeight.w700,
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 13,
                          color: appColors.homeNavy,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          strip,
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.vehicle,
    this.onTap,
  });

  final VehicleType vehicle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final photo = (vehicle.coverImageUrl ?? '').isNotEmpty
        ? vehicle.coverImageUrl
        : vehicle.imageUrl;

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          width: 96,
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 44,
                width: 82,
                child: (photo ?? '').isNotEmpty
                    ? AppNetworkImage(
                        url: photo,
                        fit: BoxFit.contain,
                        displayWidth: 82,
                        borderRadius: BorderRadius.circular(8),
                        placeholderIcon: vehicleIconFor(vehicle),
                      )
                    : _VehicleSilhouette(vehicle: vehicle),
              ),
              const Spacer(),
              Text(
                vehicle.name,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: appColors.homeNavy,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 1),
              Text(
                vehicle.isBookable
                    ? '${vehicle.passengerCapacity} Seater'
                    : 'Unavailable',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: vehicle.isBookable
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.error,
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VehicleSilhouette extends StatelessWidget {
  const _VehicleSilhouette({required this.vehicle});

  final VehicleType vehicle;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: appColors.homeSoftBlue.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Icon(
        vehicleIconFor(vehicle),
        size: 28,
        color: appColors.homeBlue,
      ),
    );
  }
}

class _CategorySkeleton extends StatelessWidget {
  const _CategorySkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 96,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    );
  }
}
