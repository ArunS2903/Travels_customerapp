import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_network_image.dart';
import '../../../../shared/widgets/status_chip.dart';
import '../../models/fleet_vehicle.dart';

/// Explicit availability status displayed on vehicle cards and details.
enum VehicleAvailabilityState {
  available('Available', Icons.check_circle_rounded),
  alreadyBooked('Already Booked', Icons.event_busy_rounded),
  underMaintenance('Under Maintenance', Icons.build_rounded);

  const VehicleAvailabilityState(this.label, this.icon);

  final String label;
  final IconData icon;

  Color get color {
    switch (this) {
      case available:
        return AppColors.success;
      case alreadyBooked:
        return AppColors.danger;
      case underMaintenance:
        return AppColors.warning;
    }
  }

  Color get softColor {
    switch (this) {
      case available:
        return AppColors.successSoft;
      case alreadyBooked:
        return AppColors.dangerSoft;
      case underMaintenance:
        return AppColors.warningSoft;
    }
  }
}

/// One vehicle in the fleet list: its cover photo, availability status
/// (Available / Already Booked / Under Maintenance), specs, and rate.
class VehicleCard extends StatelessWidget {
  const VehicleCard({
    super.key,
    required this.vehicle,
    required this.days,
    required this.onTap,
    this.availabilityState = VehicleAvailabilityState.available,
    this.onBook,
    this.isSelected = false,
  });

  final FleetVehicle vehicle;

  /// Billable days for the chosen period, or 0 when no period is chosen yet.
  final int days;

  final VoidCallback onTap;
  final VehicleAvailabilityState availabilityState;
  final VoidCallback? onBook;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final symbol = vehicle.currencySymbol;
    final hasPeriod = days > 0;
    final displayPrice = hasPeriod ? vehicle.pricePerDay * days : vehicle.pricePerDay;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: isSelected ? appColors.homeBlue : theme.colorScheme.outline,
          width: isSelected ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 164,
                  width: double.infinity,
                  child: AppNetworkImage(
                    url: vehicle.coverUrl,
                    displayWidth: MediaQuery.sizeOf(context).width,
                  ),
                ),
                Positioned(
                  left: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: _OverlayChip(
                    icon: availabilityState.icon,
                    label: availabilityState.label,
                    color: availabilityState.color,
                  ),
                ),
                if (vehicle.photoUrls.length > 1)
                  Positioned(
                    right: AppSpacing.sm,
                    top: AppSpacing.sm,
                    child: _OverlayChip(
                      icon: Icons.photo_library_rounded,
                      label: '${vehicle.photoUrls.length} photos',
                      color: Colors.black.withValues(alpha: 0.65),
                    ),
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vehicle.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: appColors.homeNavy,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              vehicle.makeAndModel,
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Formatters.money(displayPrice, symbol: symbol),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: appColors.homeNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            hasPeriod
                                ? (days == 1 ? 'for 1 day' : 'for $days days')
                                : 'per day',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      InfoPill(icon: Icons.category_rounded, label: vehicle.categoryLabel),
                      InfoPill(
                        icon: Icons.airline_seat_recline_normal_rounded,
                        label: '${vehicle.seatingCapacity} seats',
                      ),
                      InfoPill(
                        icon: Icons.local_gas_station_rounded,
                        label: vehicle.fuelLabel,
                      ),
                      InfoPill(icon: Icons.settings_rounded, label: vehicle.transmissionLabel),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),

                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${Formatters.money(vehicle.pricePerDay, symbol: symbol)}/day'
                          '${vehicle.securityDeposit > 0 ? '  |  ${Formatters.money(vehicle.securityDeposit, symbol: symbol)} deposit' : ''}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      if (onBook != null)
                        TextButton(onPressed: onBook, child: const Text('Book'))
                      else
                        Row(
                          children: [
                            Text(
                              'View details',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: appColors.homeBlue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: appColors.homeBlue,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small label over a photo.
class _OverlayChip extends StatelessWidget {
  const _OverlayChip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 2, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: Colors.white),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
