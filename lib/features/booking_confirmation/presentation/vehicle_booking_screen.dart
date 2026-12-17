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
import '../../../shared/widgets/app_network_image.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/date_input_field.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../authentication/providers/auth_controller.dart';
import '../../fleet/models/fleet_vehicle.dart';
import '../../fleet/providers/fleet_providers.dart';
import '../../fleet/providers/vehicle_cache.dart';
import '../../location/data/service_area.dart';
import '../../location/presentation/place_search_screen.dart';
import '../../location/providers/location_providers.dart';
import '../providers/booking_draft_controller.dart';

/// Trip & booking details step entered after tapping "Book This Vehicle".
///
/// Collects Pickup Location, Drop-off Location, Start Date (`DD/MM/YYYY`),
/// Return Date (`DD/MM/YYYY`), Pickup Time, and Other Required Details, then
/// proceeds via **Next** to [BookingConfirmationScreen].
class VehicleBookingScreen extends ConsumerStatefulWidget {
  const VehicleBookingScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  ConsumerState<VehicleBookingScreen> createState() =>
      _VehicleBookingScreenState();
}

class _VehicleBookingScreenState extends ConsumerState<VehicleBookingScreen> {
  final _dateInputsKey = GlobalKey<BookingDateRangeInputsState>();
  final _instructionsController = TextEditingController();
  bool _isCheckingQuote = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(bookingDraftProvider);
    _instructionsController.text = draft.specialInstructions ?? '';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(bookingDraftProvider.notifier).ensureDefaultTodayPeriod();
      if (ref.read(bookingDraftProvider).pickup == null) {
        _seedPickupFromCurrentLocation();
      }
    });
  }

  @override
  void dispose() {
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _seedPickupFromCurrentLocation() async {
    try {
      final place = await ref.read(currentPlaceProvider.future);
      if (!mounted) return;
      if (ref.read(bookingDraftProvider).pickup == null &&
          ServiceArea.isWithinRamanathapuramDistrict(place)) {
        ref.read(bookingDraftProvider.notifier).setPickup(place);
      }
    } on Object {
      // Customer can choose pickup manually if GPS is unavailable.
    }
  }

  Future<void> _locateMe() async {
    setState(() => _isLocating = true);
    ref.invalidate(currentPlaceProvider);
    try {
      final place = await ref.read(currentPlaceProvider.future);
      if (!mounted) return;
      if (!ServiceArea.isWithinRamanathapuramDistrict(place)) {
        AppFeedback.showError(context, ServiceArea.outsideDistrictMessage);
        return;
      }
      ref.read(bookingDraftProvider.notifier).setPickup(place);
      AppFeedback.showSuccess(
        context,
        'Pickup updated to ${place.shortAddress}.',
      );
    } on Object {
      if (mounted) {
        AppFeedback.showInfo(
          context,
          'Could not read current location. Choose pickup manually.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _choosePickup() async {
    final draft = ref.read(bookingDraftProvider);
    final picked = await context.push<Place>(
      AppRoutes.placeSearch,
      extra: PlaceSearchArgs(
        target: PlaceSearchTarget.pickup,
        nearLatitude: draft.pickup?.latitude,
        nearLongitude: draft.pickup?.longitude,
      ),
    );
    if (!mounted || picked == null) return;
    ref.read(bookingDraftProvider.notifier).setPickup(picked);
  }

  Future<void> _chooseDestination() async {
    final draft = ref.read(bookingDraftProvider);
    final picked = await context.push<Place>(
      AppRoutes.placeSearch,
      extra: PlaceSearchArgs(
        target: PlaceSearchTarget.destination,
        nearLatitude: draft.pickup?.latitude,
        nearLongitude: draft.pickup?.longitude,
      ),
    );
    if (!mounted || picked == null) return;
    ref.read(bookingDraftProvider.notifier).setDestination(picked);
  }

  Future<void> _pickStartTime(BookingDraft draft) async {
    var start = draft.startAt;
    if (start == null) {
      final now = DateTime.now();
      start = HireScheduleRules.pickupStartAtForDate(
        DateTime(now.year, now.month, now.day),
        now: now,
      );
      ref.read(bookingDraftProvider.notifier).setPeriod(
            startAt: start,
            endAt: BookingDraftController.defaultEndAtForStart(start),
          );
    }

    final picked = await showTimePicker(
      context: context,
      helpText: 'Select pickup time',
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (picked == null || !mounted) return;

    final updatedStart = HireScheduleRules.pickupDateTimeForTime(start, picked);
    final now = DateTime.now();
    final isToday =
        updatedStart.year == now.year &&
        updatedStart.month == now.month &&
        updatedStart.day == now.day;

    if (isToday &&
        !updatedStart.isAfter(now.add(HireScheduleRules.pickupBuffer))) {
      AppFeedback.showInfo(
        context,
        'Choose a pickup time at least 30 minutes from now.',
      );
      return;
    }

    ref.read(bookingDraftProvider.notifier).setStartDate(updatedStart);
  }

  Future<void> _onNext(FleetVehicle vehicle) async {
    FocusScope.of(context).unfocus();

    if (!(_dateInputsKey.currentState?.validateBeforeSubmit() ?? true)) {
      return;
    }

    ref
        .read(bookingDraftProvider.notifier)
        .setSpecialInstructions(_instructionsController.text);

    final draft = ref.read(bookingDraftProvider);
    if (draft.pickup == null || !draft.pickup!.hasValidCoordinates) {
      AppFeedback.showInfo(context, 'Select a pickup location to continue.');
      return;
    }
    if (!ServiceArea.isWithinRamanathapuramDistrict(draft.pickup)) {
      AppFeedback.showError(context, ServiceArea.outsideDistrictMessage);
      return;
    }
    if (draft.destination == null || !draft.destination!.hasValidCoordinates) {
      AppFeedback.showInfo(context, 'Select a drop-off location to continue.');
      return;
    }
    if (draft.pickup!.isSameLocationAs(draft.destination!)) {
      AppFeedback.showInfo(
        context,
        'Pickup and drop-off locations are the same. Choose a different drop-off location.',
      );
      return;
    }

    final period = draft.period;
    if (period == null) {
      AppFeedback.showInfo(
        context,
        'Select valid start and return dates to continue.',
      );
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startDay = DateTime(
      period.startAt.year,
      period.startAt.month,
      period.startAt.day,
    );
    if (startDay.isBefore(today)) {
      AppFeedback.showInfo(
        context,
        'Start date has passed. Choose today or a future date.',
      );
      return;
    }
    if (startDay == today &&
        period.startAt.isBefore(now.add(HireScheduleRules.pickupBuffer))) {
      final adjusted = now.add(HireScheduleRules.pickupBuffer);
      ref.read(bookingDraftProvider.notifier).setStartDate(adjusted);
    }

    final activePeriod = ref.read(bookingDraftProvider).period;
    if (activePeriod == null) return;

    setState(() => _isCheckingQuote = true);
    try {
      final quote = await ref
          .read(fleetRepositoryProvider)
          .quoteHire(vehicleId: vehicle.id, period: activePeriod);

      if (!mounted) return;

      if (!quote.isAvailable) {
        AppFeedback.showError(
          context,
          quote.conflictingDays.isEmpty
              ? '${vehicle.name} is already booked for these dates. Please choose different dates.'
              : '${vehicle.name} is already booked on ${quote.conflictingDays.join(', ')}. '
                    'Choose different dates.',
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
      if (mounted) setState(() => _isCheckingQuote = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicleState = ref.watch(vehicleDetailProvider(widget.vehicleId));
    final vehicle =
        vehicleState.valueOrNull ??
        ref.watch(cachedVehicleProvider(widget.vehicleId));
    final draft = ref.watch(bookingDraftProvider);
    final customer = ref.watch(currentCustomerProvider);

    final period = draft.period;
    final quoteState = period == null
        ? null
        : ref.watch(
            hireQuoteProvider(
              HireQuoteRequest(vehicleId: widget.vehicleId, period: period),
            ),
          );
    final quote = quoteState?.asData?.value;

    return Scaffold(
      appBar: const AppPageHeader(title: Text('Book vehicle')),
      body: vehicleState.hasError && vehicle == null
          ? ErrorView(
              error: vehicleState.error!,
              onRetry: () =>
                  ref.invalidate(vehicleDetailProvider(widget.vehicleId)),
            )
          : vehicle == null
          ? const LoadingView(message: 'Loading vehicle details')
          : _buildBody(
              context,
              vehicle: vehicle,
              draft: draft,
              customerName: customer?.fullName,
              customerPhone: customer?.phone,
              customerEmail: customer?.email,
              quote: quote,
            ),
      bottomNavigationBar: vehicle == null
          ? null
          : _buildBottomBar(context, vehicle, quote),
    );
  }

  Widget _buildBody(
    BuildContext context, {
    required FleetVehicle vehicle,
    required BookingDraft draft,
    required String? customerName,
    required String? customerPhone,
    required String? customerEmail,
    required HireQuote? quote,
  }) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    final pickupText = draft.pickup?.address ?? 'Select pickup location';
    final dropText = draft.destination?.address ?? 'Select drop-off location';

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageGutter,
        AppSpacing.md,
        AppSpacing.pageGutter,
        AppSpacing.xxl,
      ),
      children: [
        // --- Selected vehicle summary (no VehicleNo before confirmation) ---
        SectionCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox(
                  height: 68,
                  width: 92,
                  child: AppNetworkImage(
                    url: vehicle.coverUrl,
                    displayWidth: 92,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: appColors.homeNavy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (vehicle.seatingCapacity > 0)
                          '${vehicle.seatingCapacity} seats',
                        if (vehicle.fuelType.isNotEmpty) vehicle.fuelLabel,
                        if (vehicle.transmission.isNotEmpty)
                          vehicle.transmissionLabel,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    if (vehicle.pricePerDay != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${Formatters.money(vehicle.pricePerDay, symbol: vehicle.currencySymbol)} / day',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: appColors.homeBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // --- Locations ------------------------------------------------------
        SectionCard(
          title: 'Locations',
          icon: Icons.route_rounded,
          child: Column(
            children: [
              _PickerTile(
                icon: Icons.location_on_rounded,
                iconColor: appColors.homeBlue,
                label: 'Pickup Location',
                value: pickupText,
                isPlaceholder: draft.pickup == null,
                onTap: _choosePickup,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: _isLocating ? null : _locateMe,
                      tooltip: 'Use current GPS location',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minHeight: 28,
                        minWidth: 28,
                      ),
                      icon: _isLocating
                          ? SizedBox(
                              height: 14,
                              width: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: appColors.homeBlue,
                              ),
                            )
                          : Icon(
                              Icons.my_location_rounded,
                              size: 17,
                              color: appColors.homeBlue,
                            ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: appColors.homeNavy,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _PickerTile(
                icon: Icons.flag_rounded,
                iconColor: AppColors.danger,
                label: 'Drop-off Location',
                value: dropText,
                isPlaceholder: draft.destination == null,
                onTap: _chooseDestination,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (draft.hasRoute)
                      IconButton(
                        onPressed: () {
                          final swapped = ref
                              .read(bookingDraftProvider.notifier)
                              .swapPickupAndDestination();
                          if (!swapped) {
                            AppFeedback.showError(
                              context,
                              ServiceArea.outsideDistrictMessage,
                            );
                          }
                        },
                        tooltip: 'Swap pickup and drop-off',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minHeight: 28,
                          minWidth: 28,
                        ),
                        icon: Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: appColors.homeBlue,
                        ),
                      ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: appColors.homeNavy,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // --- Dates & Pickup Time -------------------------------------------
        SectionCard(
          title: 'Schedule',
          icon: Icons.event_note_rounded,
          child: Column(
            children: [
              BookingDateRangeInputs(key: _dateInputsKey),
              const SizedBox(height: AppSpacing.sm),
              _PickerTile(
                icon: Icons.access_time_rounded,
                iconColor: appColors.homeBlue,
                label: 'Pickup Time',
                value: draft.startAt == null
                    ? 'Select pickup time'
                    : Formatters.time(draft.startAt),
                isPlaceholder: draft.startAt == null,
                onTap: () => _pickStartTime(draft),
              ),
              if (quote != null && !quote.isAvailable) ...[
                const SizedBox(height: AppSpacing.md),
                AppBanner(
                  icon: Icons.event_busy_rounded,
                  accent: AppColors.danger,
                  message: quote.conflictingDays.isEmpty
                      ? 'This vehicle is already booked for these dates.'
                      : 'Already booked on ${quote.conflictingDays.join(', ')}. Choose different dates.',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // --- Other Required Details ----------------------------------------
        SectionCard(
          title: 'Other Required Details',
          icon: Icons.assignment_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if ((customerName ?? '').isNotEmpty)
                InfoRow(label: 'Passenger Name', value: customerName!),
              if ((customerPhone ?? '').isNotEmpty)
                InfoRow(
                  label: 'Mobile Number',
                  value: Formatters.phone(customerPhone),
                ),
              if ((customerEmail ?? '').isNotEmpty)
                InfoRow(label: 'Email', value: customerEmail!),
              if ((customerName ?? '').isNotEmpty ||
                  (customerPhone ?? '').isNotEmpty ||
                  (customerEmail ?? '').isNotEmpty)
                const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _instructionsController,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Additional details / Note for operator',
                  hintText:
                      'Pickup landmark, flight/train details, or special requests (optional)',
                  counterText: '',
                ),
                onChanged: (value) => ref
                    .read(bookingDraftProvider.notifier)
                    .setSpecialInstructions(value),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    FleetVehicle vehicle,
    HireQuote? quote,
  ) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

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
          if (quote != null && quote.isAvailable)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${quote.days == 1 ? '1 day' : '${quote.days} days'} estimated total',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  Text(
                    Formatters.money(
                      quote.amountDue,
                      symbol: quote.currencySymbol,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: appColors.homeNavy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          PrimaryButton(
            label: 'Next',
            icon: Icons.arrow_forward_rounded,
            isLoading: _isCheckingQuote,
            onPressed: _isCheckingQuote || vehicle.isUnderMaintenance
                ? null
                : () => _onNext(vehicle),
          ),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onTap,
    this.isPlaceholder = false,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isPlaceholder;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: iconColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isPlaceholder
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              trailing ??
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: appColors.homeBlue,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
