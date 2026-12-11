import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/state_views.dart';
import '../../booking_confirmation/providers/booking_draft_controller.dart';
import '../models/fleet_vehicle.dart';
import '../providers/fleet_providers.dart';
import 'widgets/vehicle_card.dart';

enum _VehicleFilter {
  all('All'),
  available('Available'),
  booked('Already Booked');

  const _VehicleFilter(this.label);
  final String label;
}

/// Displays all vehicles in the fleet, clearly indicating whether each vehicle
/// is Available, Already Booked, or Under Maintenance (for the selected dates
/// when dates are chosen, or overall status when browsing without dates).
class AvailableVehiclesScreen extends ConsumerStatefulWidget {
  const AvailableVehiclesScreen({super.key});

  @override
  ConsumerState<AvailableVehiclesScreen> createState() =>
      _AvailableVehiclesScreenState();
}

class _AvailableVehiclesScreenState
    extends ConsumerState<AvailableVehiclesScreen> {
  _VehicleFilter _filter = _VehicleFilter.all;

  VehicleAvailabilityState _statusFor(
    FleetVehicle vehicle,
    Set<String>? freeForPeriodIds,
    {required bool hasPeriod, required bool hasCompleteAvailability}
  ) {
    if (vehicle.isUnderMaintenance) {
      return VehicleAvailabilityState.underMaintenance;
    }
    if (hasPeriod) {
      if (freeForPeriodIds?.contains(vehicle.id) == true) {
        return VehicleAvailabilityState.available;
      }
      return hasCompleteAvailability
          ? VehicleAvailabilityState.alreadyBooked
          : VehicleAvailabilityState.unknown;
    }
    if (vehicle.availabilityStatus == 'booked') {
      return VehicleAvailabilityState.alreadyBooked;
    }
    return vehicle.isAvailable
        ? VehicleAvailabilityState.available
        : VehicleAvailabilityState.unknown;
  }

  Future<void> _pickDates(BookingDraft draft) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initialStart =
        draft.startAt != null && !DateUtils.dateOnly(draft.startAt!).isBefore(today)
            ? DateUtils.dateOnly(draft.startAt!)
            : today;
    final initialEnd =
        draft.endAt != null && DateUtils.dateOnly(draft.endAt!).isAfter(initialStart)
            ? DateUtils.dateOnly(draft.endAt!)
            : initialStart.add(const Duration(days: 1));

    final picked = await showDateRangePicker(
      context: context,
      helpText: 'Select booking dates',
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
    );
    if (picked == null || !mounted) return;

    final startAt = DateTime(
      picked.start.year,
      picked.start.month,
      picked.start.day,
      9,
    );
    final adjustedStart =
        DateUtils.dateOnly(startAt) == today &&
                !startAt.isAfter(now.add(const Duration(minutes: 30)))
            ? now.add(const Duration(minutes: 30))
            : startAt;
    var endAt = DateTime(
      picked.end.year,
      picked.end.month,
      picked.end.day,
      9,
    );
    if (!endAt.isAfter(adjustedStart)) {
      endAt = adjustedStart.add(const Duration(days: 1));
    }

    ref.read(bookingDraftProvider.notifier).setPeriod(
          startAt: adjustedStart,
          endAt: endAt,
        );
  }

  void _refresh(HirePeriod? period) {
    ref.invalidate(allFleetVehiclesProvider);
    if (period != null) {
      ref.invalidate(availableVehiclesProvider(period));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final draft = ref.watch(bookingDraftProvider);
    final period = draft.period;

    final allVehiclesState = ref.watch(allFleetVehiclesProvider);
    final availableForPeriodState =
        period == null ? null : ref.watch(availableVehiclesProvider(period));

    final freeIds = availableForPeriodState?.maybeWhen(
      data: (page) => page.items.map((v) => v.id).toSet(),
      orElse: () => null,
    );
    final hasCompleteAvailability = availableForPeriodState?.asData?.value.hasMore == false;

    return Scaffold(
      appBar: AppPageHeader(
        title: const Text('Available Vehicles'),
        actions: [
          IconButton(
            onPressed: () => _refresh(period),
            tooltip: 'Refresh vehicles',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          _PeriodBar(
            period: period,
            isCheckingDates: availableForPeriodState?.isLoading ?? false,
            onChange: () => _pickDates(draft),
          ),
          Expanded(
            child: allVehiclesState.when(
              loading: () => const LoadingView(message: 'Loading all vehicles'),
              error: (error, _) => ErrorView(
                error: error,
                onRetry: () => _refresh(period),
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return EmptyView(
                    icon: Icons.no_transfer_rounded,
                    title: 'No vehicles found',
                    message: 'There are no active vehicles in the fleet right now.',
                    actionLabel: 'Go to home',
                    onAction: () => context.go(AppRoutes.home),
                  );
                }

                final itemsWithStatus = page.items
                    .map(
                      (vehicle) => (
                        vehicle: vehicle,
                        status: _statusFor(vehicle, freeIds, hasPeriod: period != null, hasCompleteAvailability: hasCompleteAvailability),
                      ),
                    )
                    .toList();

                final availableCount = itemsWithStatus
                    .where((e) => e.status == VehicleAvailabilityState.available)
                    .length;
                final bookedCount = itemsWithStatus
                    .where((e) => e.status == VehicleAvailabilityState.alreadyBooked)
                    .length;

                final filtered = switch (_filter) {
                  _VehicleFilter.all => itemsWithStatus,
                  _VehicleFilter.available => itemsWithStatus
                      .where((e) => e.status == VehicleAvailabilityState.available)
                      .toList(),
                  _VehicleFilter.booked => itemsWithStatus
                      .where((e) => e.status == VehicleAvailabilityState.alreadyBooked)
                      .toList(),
                };

                return RefreshIndicator(
                  onRefresh: () async {
                    _refresh(period);
                    await ref.read(allFleetVehiclesProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageGutter,
                      AppSpacing.md,
                      AppSpacing.pageGutter,
                      AppSpacing.xxl,
                    ),
                    itemCount: filtered.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.lg),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _FilterChip(
                                    label: 'All (${itemsWithStatus.length})',
                                    isSelected: _filter == _VehicleFilter.all,
                                    onTap: () =>
                                        setState(() => _filter = _VehicleFilter.all),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterChip(
                                    label: 'Available ($availableCount)',
                                    isSelected: _filter == _VehicleFilter.available,
                                    onTap: () => setState(
                                      () => _filter = _VehicleFilter.available,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _FilterChip(
                                    label: 'Already Booked ($bookedCount)',
                                    isSelected: _filter == _VehicleFilter.booked,
                                    onTap: () =>
                                        setState(() => _filter = _VehicleFilter.booked),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'Tap any vehicle to view details and availability',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: appColors.homeNavy.withValues(alpha: 0.78),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        );
                      }

                      final entry = filtered[index - 1];
                      return VehicleCard(
                        vehicle: entry.vehicle,
                        availabilityState: entry.status,
                        isSelected: draft.vehicle?.id == entry.vehicle.id,
                        onTap: () => context.push(
                          AppRoutes.vehicleDetailsFor(entry.vehicle.id),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Material(
      color: isSelected ? appColors.homeBlue : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: isSelected
                  ? appColors.homeBlue
                  : theme.colorScheme.outline,
            ),
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: isSelected ? Colors.white : appColors.homeNavy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// The chosen dates (or prompt to pick dates) pinned above the fleet list.
class _PeriodBar extends StatelessWidget {
  const _PeriodBar({
    required this.period,
    required this.isCheckingDates,
    required this.onChange,
  });

  final HirePeriod? period;
  final bool isCheckingDates;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageGutter,
        AppSpacing.md,
        AppSpacing.pageGutter,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(bottom: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.event_available_rounded,
            size: 19,
            color: appColors.homeBlue,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  period == null ? 'All Fleet Vehicles' : 'Selected Booking Dates',
                  style: theme.textTheme.labelSmall,
                ),
                Text(
                  period == null
                      ? 'Select dates to check live slot availability'
                      : '${Formatters.date(period!.startAt)} to ${Formatters.date(period!.endAt)}'
                          '  |  ${period!.days == 1 ? '1 day' : '${period!.days} days'}'
                          '${isCheckingDates ? ' (checking...)' : ''}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: appColors.homeNavy,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: Text(period == null ? 'Select Dates' : 'Change'),
          ),
        ],
      ),
    );
  }
}
