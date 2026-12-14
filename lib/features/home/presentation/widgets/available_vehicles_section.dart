import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_network_image.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../fleet/models/fleet_vehicle.dart';
import '../../../fleet/providers/fleet_providers.dart';

/// The fleet that can be hired right now, on the home screen.
///
/// Everything here comes from `GET /vehicles` through
/// [allFleetVehiclesProvider] - there is no seeded list behind it, which is
/// why the empty state is a real state rather than a thing that never happens:
/// a small operator with every car out genuinely has nothing to show, and
/// saying so plainly is better than an empty strip that looks broken.
class AvailableVehiclesSection extends ConsumerWidget {
  const AvailableVehiclesSection({
    super.key,
    this.onTapViewAll,
    this.onTapVehicle,
  });

  final VoidCallback? onTapViewAll;
  final ValueChanged<FleetVehicle>? onTapVehicle;

  /// Tall enough for a photograph, a name, a line of specification and a
  /// price without any of them having to shrink.
  static const double _stripHeight = 214;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final state = ref.watch(allFleetVehiclesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Available Vehicles',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: appColors.homeNavy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (onTapViewAll != null)
              InkWell(
                onTap: onTapViewAll,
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
                          color: appColors.homeBlue,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 15,
                        color: appColors.homeBlue,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm + 2),
        SizedBox(
          height: _stripHeight,
          child: state.when(
            // Skeletons rather than a spinner: the strip keeps its height and
            // the page below it does not jump when the vehicles land.
            loading: () => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: 3,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (_, __) => const _VehicleSkeleton(),
            ),
            error: (error, _) => Center(
              child: ErrorView(
                error: error,
                compact: true,
                onRetry: () => ref.invalidate(allFleetVehiclesProvider),
              ),
            ),
            data: (page) {
              // The section says "available", so it shows what can actually be
              // hired. A car already out is not an option, and listing it with
              // a red chip would read as a fault rather than a fact.
              final vehicles = page.items
                  .where(
                    (vehicle) =>
                        vehicle.isAvailable && !vehicle.isUnderMaintenance,
                  )
                  .toList();

              if (vehicles.isEmpty) return const _NoVehicles();

              return ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: vehicles.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (context, index) {
                  final vehicle = vehicles[index];
                  return _VehicleCard(
                    vehicle: vehicle,
                    onTap: onTapVehicle == null
                        ? null
                        : () => onTapVehicle!(vehicle),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// One vehicle: photograph, name, what it is, and what it costs.
class _VehicleCard extends StatelessWidget {
  const _VehicleCard({required this.vehicle, this.onTap});

  final FleetVehicle vehicle;
  final VoidCallback? onTap;

  static const double width = 196;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    final specs = [
      if (vehicle.seatingCapacity > 0) '${vehicle.seatingCapacity} seats',
      if (vehicle.fuelType.isNotEmpty) vehicle.fuelLabel,
      if (vehicle.transmission.isNotEmpty)
        vehicle.transmissionLabel,
    ].join('  ·  ');

    return SizedBox(
      width: width,
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Ink(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: theme.colorScheme.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: appColors.cardElevationShadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.lg),
                      ),
                      child: SizedBox(
                        height: 104,
                        width: double.infinity,
                        child: AppNetworkImage(
                          url: vehicle.coverUrl,
                          displayWidth: width,
                        ),
                      ),
                    ),
                    const Positioned(
                      top: AppSpacing.sm,
                      left: AppSpacing.sm,
                      child: _AvailableChip(),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: appColors.homeNavy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        specs.isEmpty
                            ? vehicle.categoryLabel
                            : specs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: vehicle.pricePerDay != null
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          Formatters.money(
                                            vehicle.pricePerDay,
                                            symbol: vehicle.currencySymbol,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                color: appColors.homeBlue,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        '/day',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  )
                                : Text(
                                    vehicle.categoryLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall,
                                  ),
                          ),
                          Text(
                            'Details',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: appColors.homeBlue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 15,
                            color: appColors.homeBlue,
                          ),
                        ],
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

/// The availability status, as a chip over the photograph.
class _AvailableChip extends StatelessWidget {
  const _AvailableChip();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.success,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 11,
            color: Colors.white,
          ),
          const SizedBox(width: 4),
          Text(
            'Available',
            style: theme.textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when the fleet replied, and nothing in it is free.
class _NoVehicles extends StatelessWidget {
  const _NoVehicles();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: appColors.homeSoftBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.no_transfer_rounded,
              color: appColors.homeBlue,
              size: 22,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'No vehicles free right now',
            style: theme.textTheme.titleSmall?.copyWith(
              color: appColors.homeNavy,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Every vehicle is currently out. Try different dates, or check back shortly.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// A card-shaped placeholder, so the strip holds its shape while it loads.
class _VehicleSkeleton extends StatelessWidget {
  const _VehicleSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: _VehicleCard.width,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    );
  }
}
