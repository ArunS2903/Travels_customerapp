import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/place.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../booking_confirmation/providers/booking_draft_controller.dart';
import '../../location/presentation/place_search_screen.dart';
import '../models/fleet_vehicle.dart';
import '../providers/fleet_providers.dart';
import '../providers/vehicle_cache.dart';
import 'widgets/vehicle_card.dart';
import 'widgets/vehicle_photo_gallery.dart';

/// Full vehicle details: gallery, unmistakable Available / Already Booked
/// status indicator, pricing, specifications, features, taken dates, and
/// booking controls.
class VehicleDetailsScreen extends ConsumerStatefulWidget {
  const VehicleDetailsScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  ConsumerState<VehicleDetailsScreen> createState() =>
      _VehicleDetailsScreenState();
}

class _VehicleDetailsScreenState extends ConsumerState<VehicleDetailsScreen> {
  bool _isSelecting = false;

  Future<void> _refresh() async {
    ref.invalidate(vehicleDetailProvider(widget.vehicleId));
    ref.invalidate(vehicleAvailabilityProvider(widget.vehicleId));
    await ref.read(vehicleDetailProvider(widget.vehicleId).future);
  }

  /// Determines whether the vehicle is Available, Already Booked, or Under
  /// Maintenance for the selected period (or current status when no period is set).
  VehicleAvailabilityState _resolveAvailabilityState(
    FleetVehicle vehicle,
    VehicleAvailability? availability,
    HirePeriod? period,
  ) {
    if (vehicle.isUnderMaintenance || (availability?.underMaintenance ?? false)) {
      return VehicleAvailabilityState.underMaintenance;
    }

    if (period != null && availability != null) {
      var cursor = DateUtils.dateOnly(period.startAt);
      final endDay = DateUtils.dateOnly(period.endAt);
      do {
        if (availability.isTaken(cursor)) {
          return VehicleAvailabilityState.alreadyBooked;
        }
        cursor = cursor.add(const Duration(days: 1));
      } while (cursor.isBefore(endDay));
      return VehicleAvailabilityState.available;
    }

    if (vehicle.availabilityStatus == 'booked' ||
        !vehicle.isAvailable ||
        (availability?.isTaken(DateTime.now()) ?? false)) {
      return VehicleAvailabilityState.alreadyBooked;
    }

    return VehicleAvailabilityState.available;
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

  Future<void> _selectVehicle(FleetVehicle vehicle) async {
    var draft = ref.read(bookingDraftProvider);
    final period = draft.period;

    if (period == null) {
      await _pickDates(draft);
      return;
    }

    if (draft.pickup == null) {
      final pickedPickup = await context.push<Place>(
        AppRoutes.placeSearch,
        extra: const PlaceSearchArgs(target: PlaceSearchTarget.pickup),
      );
      if (!mounted || pickedPickup == null) return;
      ref.read(bookingDraftProvider.notifier).setPickup(pickedPickup);
      draft = ref.read(bookingDraftProvider);
    }

    if (draft.destination == null) {
      final pickedDestination = await context.push<Place>(
        AppRoutes.placeSearch,
        extra: PlaceSearchArgs(
          target: PlaceSearchTarget.destination,
          nearLatitude: draft.pickup?.latitude,
          nearLongitude: draft.pickup?.longitude,
        ),
      );
      if (!mounted || pickedDestination == null) return;
      ref.read(bookingDraftProvider.notifier).setDestination(pickedDestination);
      draft = ref.read(bookingDraftProvider);
    }

    if (!draft.isReadyToSearch) {
      AppFeedback.showInfo(
        context,
        'Choose a different drop location before booking.',
      );
      return;
    }

    setState(() => _isSelecting = true);

    try {
      final quote = await ref
          .read(fleetRepositoryProvider)
          .quoteHire(vehicleId: vehicle.id, period: period);

      if (!mounted) return;

      if (!quote.isAvailable) {
        AppFeedback.showError(
          context,
          quote.conflictingDays.isEmpty
              ? '${vehicle.name} is already booked for these dates. Please choose another vehicle.'
              : '${vehicle.name} is already booked on ${quote.conflictingDays.join(', ')}. '
                    'Choose different dates or another vehicle.',
        );
        ref.invalidate(vehicleAvailabilityProvider(widget.vehicleId));
        return;
      }

      ref
          .read(bookingDraftProvider.notifier)
          .selectVehicle(quote.vehicle, quote: quote);
      context.push(AppRoutes.bookingConfirmation);
    } on ApiException catch (error) {
      if (mounted) AppFeedback.showError(context, error);
    } finally {
      if (mounted) setState(() => _isSelecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleDetailProvider(widget.vehicleId));
    final availabilityState =
        ref.watch(vehicleAvailabilityProvider(widget.vehicleId));
    final draft = ref.watch(bookingDraftProvider);

    final vehicle =
        vehicleState.valueOrNull ??
        ref.watch(cachedVehicleProvider(widget.vehicleId));
    final availability = availabilityState.valueOrNull;
    final hardError = vehicleState.hasError && vehicle == null;

    final status = vehicle == null
        ? VehicleAvailabilityState.available
        : _resolveAvailabilityState(vehicle, availability, draft.period);

    return Scaffold(
      appBar: AppBar(
        title: Text(vehicle?.name ?? 'Vehicle Details'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh',
            icon: vehicleState.isLoading && vehicle != null
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: hardError
          ? ErrorView(error: vehicleState.error!, onRetry: _refresh)
          : vehicle == null
          ? const LoadingView(message: 'Loading vehicle details')
          : _buildBody(
              vehicle,
              draft,
              status,
              isCheckingAvailability: availabilityState.isLoading,
              isStale: vehicleState.hasError,
            ),
      bottomNavigationBar: vehicle == null
          ? null
          : _buildBottomBar(vehicle, draft, status),
    );
  }

  Widget _buildBody(
    FleetVehicle vehicle,
    BookingDraft draft,
    VehicleAvailabilityState status, {
    bool isCheckingAvailability = false,
    bool isStale = false,
  }) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final symbol = vehicle.currencySymbol;
    final period = draft.period;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.lg,
          AppSpacing.pageGutter,
          AppSpacing.xxl,
        ),
        children: [
          if (isStale)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: AppBanner(
                icon: Icons.cloud_off_rounded,
                accent: AppColors.warning,
                message:
                    'Showing the details we already had - we could not reach the '
                    'operator just now. The price is confirmed before you book.',
                actionLabel: 'Try again',
                onAction: _refresh,
              ),
            ),

          // --- Photographs --------------------------------------------------
          VehiclePhotoGallery(
            photoUrls: vehicle.photoUrls,
            heroTitle: vehicle.name,
            height: 230,
          ),
          const SizedBox(height: AppSpacing.lg),

          // --- Clear Availability Banner (Available vs Already Booked) ------
          _AvailabilityStatusBanner(
            status: status,
            period: period,
            isLoading: isCheckingAvailability,
            onPickDates: () => _pickDates(draft),
          ),
          const SizedBox(height: AppSpacing.lg),

          if (!vehicle.hasPhotos)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: AppBanner(
                icon: Icons.photo_camera_back_outlined,
                accent: AppColors.info,
                message:
                    'The operator has not uploaded photographs of this vehicle yet. '
                    'Its specifications below are complete.',
              ),
            ),

          // --- Name and headline facts --------------------------------------
          SectionCard(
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
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: appColors.homeNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            vehicle.makeAndModel,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    _StatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    InfoPill(
                      icon: Icons.category_rounded,
                      label: vehicle.categoryLabel,
                    ),
                    InfoPill(
                      icon: Icons.airline_seat_recline_normal_rounded,
                      label: '${vehicle.seatingCapacity} seats',
                    ),
                    InfoPill(
                      icon: Icons.local_gas_station_rounded,
                      label: vehicle.fuelLabel,
                    ),
                    InfoPill(
                      icon: Icons.settings_rounded,
                      label: vehicle.transmissionLabel,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // --- What it costs ------------------------------------------------
          SectionCard(
            title: 'Price',
            icon: Icons.sell_rounded,
            child: Column(
              children: [
                InfoRow(
                  label: 'Daily rate',
                  value: Formatters.money(vehicle.pricePerDay, symbol: symbol),
                ),
                if (vehicle.pricePerKm != null)
                  InfoRow(
                    label: 'Per kilometre',
                    value: Formatters.money(vehicle.pricePerKm, symbol: symbol),
                  ),
                InfoRow(
                  label: 'Security deposit',
                  value: vehicle.securityDeposit > 0
                      ? '${Formatters.money(vehicle.securityDeposit, symbol: symbol)} (refundable)'
                      : 'None',
                ),
                if (period != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.sm),
                  InfoRow(
                    label: period.days == 1
                        ? 'Hire charge for 1 day'
                        : 'Hire charge for ${period.days} days',
                    value: Formatters.money(
                      vehicle.pricePerDay * period.days,
                      symbol: symbol,
                    ),
                  ),
                  InfoRow(
                    label: 'Estimated total',
                    value: Formatters.money(
                      vehicle.pricePerDay * period.days +
                          vehicle.securityDeposit,
                      symbol: symbol,
                    ),
                    emphasised: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      'The operator confirms the exact total on the next screen.',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // --- Specifications -----------------------------------------------
          SectionCard(
            title: 'Specifications',
            icon: Icons.tune_rounded,
            child: Column(
              children: [
                InfoRow(label: 'Brand', value: vehicle.brand),
                InfoRow(label: 'Model', value: vehicle.model),
                InfoRow(label: 'Year', value: '${vehicle.year}'),
                InfoRow(label: 'Category', value: vehicle.categoryLabel),
                InfoRow(
                  label: 'Seating capacity',
                  value: '${vehicle.seatingCapacity}',
                ),
                InfoRow(label: 'Fuel type', value: vehicle.fuelLabel),
                InfoRow(
                  label: 'Transmission',
                  value: vehicle.transmissionLabel,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // --- Features -----------------------------------------------------
          if (vehicle.features.isNotEmpty) ...[
            SectionCard(
              title: 'Features',
              icon: Icons.checklist_rounded,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: vehicle.features
                    .map(
                      (feature) =>
                          InfoPill(icon: Icons.check_rounded, label: feature),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // --- Description --------------------------------------------------
          if (vehicle.description.trim().isNotEmpty) ...[
            SectionCard(
              title: 'About this vehicle',
              icon: Icons.notes_rounded,
              child: Text(
                vehicle.description,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],

          // --- Dates already taken ------------------------------------------
          _TakenDatesCard(vehicleId: widget.vehicleId),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    FleetVehicle vehicle,
    BookingDraft draft,
    VehicleAvailabilityState status,
  ) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final period = draft.period;
    final symbol = vehicle.currencySymbol;
    final isBlocked = status != VehicleAvailabilityState.available;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageGutter,
        AppSpacing.md,
        AppSpacing.pageGutter,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (period == null)
            PrimaryButton(
              label: status == VehicleAvailabilityState.alreadyBooked
                  ? 'Check Free Dates to Book'
                  : 'Select Dates to Book',
              icon: Icons.calendar_month_rounded,
              onPressed: vehicle.isUnderMaintenance
                  ? null
                  : () => _pickDates(draft),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${Formatters.date(period.startAt)} - ${Formatters.date(period.endAt)}'
                        ' (${period.days == 1 ? '1 day' : '${period.days} days'})',
                        style: theme.textTheme.labelSmall,
                      ),
                      Text(
                        Formatters.money(
                          vehicle.pricePerDay * period.days +
                              vehicle.securityDeposit,
                          symbol: symbol,
                        ),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: appColors.homeNavy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => _pickDates(draft),
                  child: const Text('Change Dates'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: status == VehicleAvailabilityState.alreadyBooked
                  ? 'Already Booked for Selected Dates'
                  : status == VehicleAvailabilityState.underMaintenance
                      ? 'Under Maintenance'
                      : 'Book This Vehicle',
              icon: status == VehicleAvailabilityState.alreadyBooked
                  ? Icons.event_busy_rounded
                  : Icons.event_available_rounded,
              isLoading: _isSelecting,
              onPressed: _isSelecting || isBlocked
                  ? null
                  : () => _selectVehicle(vehicle),
            ),
          ],
        ],
      ),
    );
  }
}

class _AvailabilityStatusBanner extends StatelessWidget {
  const _AvailabilityStatusBanner({
    required this.status,
    required this.period,
    required this.isLoading,
    required this.onPickDates,
  });

  final VehicleAvailabilityState status;
  final HirePeriod? period;
  final bool isLoading;
  final VoidCallback onPickDates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = status.color;
    final bg = isDark ? color.withValues(alpha: 0.16) : status.softColor;

    final String message;
    if (isLoading) {
      message = 'Checking live booking calendar for this vehicle...';
    } else if (status == VehicleAvailabilityState.underMaintenance) {
      message =
          'This vehicle is currently under maintenance and cannot be booked.';
    } else if (status == VehicleAvailabilityState.alreadyBooked) {
      message = period != null
          ? 'Already Booked for ${Formatters.date(period!.startAt)} - ${Formatters.date(period!.endAt)}. Choose different dates or another vehicle.'
          : 'This vehicle is Already Booked on upcoming dates. Check the taken dates below or select free dates.';
    } else {
      message = period != null
          ? 'Available for your selected dates (${Formatters.date(period!.startAt)} - ${Formatters.date(period!.endAt)}).'
          : 'This vehicle is Available. Select your booking dates to proceed.';
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(status.icon, size: 24, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (status != VehicleAvailabilityState.underMaintenance)
            TextButton(
              onPressed: onPickDates,
              child: Text(period == null ? 'Pick Dates' : 'Change'),
            ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final VehicleAvailabilityState status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final color = status.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? color.withValues(alpha: 0.18) : status.softColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// The days this vehicle is already booked, so a customer can see why a date
/// is unavailable and pick around it.
class _TakenDatesCard extends ConsumerWidget {
  const _TakenDatesCard({required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(vehicleAvailabilityProvider(vehicleId));

    return state.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (availability) {
        if (availability.underMaintenance) {
          return AppBanner(
            icon: Icons.build_rounded,
            accent: AppColors.warning,
            message:
                'This vehicle is off the road for maintenance and cannot be booked '
                'at the moment.',
          );
        }

        if (availability.takenDays.isEmpty) {
          return SectionCard(
            title: 'Availability Calendar',
            icon: Icons.event_available_rounded,
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Available for the next 90 days (no existing bookings).',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          );
        }

        final upcoming = [...availability.takenDays]..sort();
        final shown = upcoming.take(12).toList();

        return SectionCard(
          title: 'Already Booked Dates',
          icon: Icons.event_busy_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: shown
                    .map(
                      (day) => InfoPill(
                        icon: Icons.block_rounded,
                        label: _prettyDay(day),
                      ),
                    )
                    .toList(),
              ),
              if (upcoming.length > shown.length)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    'and ${upcoming.length - shown.length} more date'
                    '${upcoming.length - shown.length == 1 ? '' : 's'}.',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _prettyDay(String dayKey) {
    final parsed = DateTime.tryParse(dayKey);
    if (parsed == null) return dayKey;
    return Formatters.date(parsed).replaceAll(RegExp(r' \d{4}$'), '');
  }
}
