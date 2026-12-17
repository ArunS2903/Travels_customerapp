import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/place.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/help_sheet.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../shared/widgets/theme_mode_selector.dart';
import '../../authentication/models/customer.dart';
import '../../authentication/providers/auth_controller.dart';
import '../../booking_confirmation/providers/booking_creation_controller.dart';
import '../../booking_confirmation/providers/booking_draft_controller.dart';
import '../../booking_details/models/booking.dart';
import '../../fleet/providers/fleet_providers.dart';
import '../../location/data/location_service.dart';
import '../../location/data/service_area.dart';
import '../../location/presentation/place_search_screen.dart';
import '../../location/providers/location_providers.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../realtime/socket_service.dart';
import 'widgets/booking_information_card.dart';
import 'widgets/home_bottom_nav.dart';
import 'widgets/home_exit_scope.dart';
import 'widgets/home_header.dart';
import 'widgets/available_vehicles_section.dart';
import 'widgets/home_promo_slider.dart';
import 'widgets/quick_actions_row.dart';

/// The booking entry point, with current fleet and booking history.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();
  bool _hasSeededPickup = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(bookingDraftProvider.notifier).ensureDefaultTodayPeriod();
      _seedPickupFromLocation();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Fills the pickup from the device location, once, and only if the customer
  /// has not already set one.
  Future<void> _seedPickupFromLocation() async {
    if (_hasSeededPickup) return;
    _hasSeededPickup = true;

    if (ref.read(bookingDraftProvider).pickup != null) return;

    try {
      final place = await ref.read(currentPlaceProvider.future);
      if (!mounted) return;
      if (ref.read(bookingDraftProvider).pickup != null) return;
      if (!ServiceArea.isWithinRamanathapuramDistrict(place)) return;
      ref.read(bookingDraftProvider.notifier).setPickup(place);
    } on Object {
      // Handled by the location banner below; nothing to do here.
    }
  }

  Future<void> _locateMe() async {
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
        'Location updated to ${place.shortAddress}.',
      );
    } on Object {
      // Banner handles location error details.
    }
  }

  Future<void> _choosePickup() async {
    final draft = ref.read(bookingDraftProvider);

    final result = await context.push<Place>(
      AppRoutes.placeSearch,
      extra: PlaceSearchArgs(
        target: PlaceSearchTarget.pickup,
        nearLatitude: draft.pickup?.latitude,
        nearLongitude: draft.pickup?.longitude,
      ),
    );

    if (!mounted || result == null) return;
    ref.read(bookingDraftProvider.notifier).setPickup(result);
  }

  Future<void> _chooseDestination() async {
    final draft = ref.read(bookingDraftProvider);

    final result = await context.push<Place>(
      AppRoutes.placeSearch,
      extra: PlaceSearchArgs(
        target: PlaceSearchTarget.destination,
        nearLatitude: draft.pickup?.latitude,
        nearLongitude: draft.pickup?.longitude,
      ),
    );

    if (!mounted || result == null) return;
    ref.read(bookingDraftProvider.notifier).setDestination(result);
  }

  /// Validates the selected booking period and navigates to Available Vehicles.
  void _findVehicles() {
    ref.read(bookingDraftProvider.notifier).ensureDefaultTodayPeriod();
    final draft = ref.read(bookingDraftProvider);

    if (draft.hasPeriod) {
      final startAt = draft.startAt!;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final pickupDate = DateTime(startAt.year, startAt.month, startAt.day);
      if (pickupDate.isBefore(today)) {
        AppFeedback.showInfo(
          context,
          'Your booking date has passed. Choose a new booking date.',
        );
        return;
      }

      if (pickupDate == today &&
          startAt.isBefore(now.add(BookingInformationCard.pickupBuffer))) {
        final updatedStart = now.add(BookingInformationCard.pickupBuffer);
        ref.read(bookingDraftProvider.notifier).setStartDate(updatedStart);
      }
    }

    if (draft.pickup != null &&
        !ServiceArea.isWithinRamanathapuramDistrict(draft.pickup)) {
      AppFeedback.showError(context, ServiceArea.outsideDistrictMessage);
      return;
    }

    if (draft.hasRoute && !draft.isReadyToSearch) {
      AppFeedback.showInfo(
        context,
        'Your From and To locations are the same place. Choose a different drop location.',
      );
      return;
    }

    context.push(AppRoutes.availableVehicles);
  }

  void _openAvailableVehicles() {
    context.push(AppRoutes.availableVehicles);
  }

  Future<void> _useSavedAddress(SavedAddress address) async {
    final place = address.toPlace();
    final draft = ref.read(bookingDraftProvider);

    if (draft.pickup != null && draft.pickup!.isSameLocationAs(place)) {
      AppFeedback.showInfo(
        context,
        'You are already at your ${address.label.toLowerCase()}.',
      );
      return;
    }

    ref.read(bookingDraftProvider.notifier).setDestination(place);
    AppFeedback.showSuccess(
      context,
      'Drop set to ${address.label}. Tap Search Vehicles to pick a car.',
    );
  }

  Future<void> _refresh() async {
    ref.invalidate(currentPlaceProvider);
    // The fleet changes as other customers book, so a pull-to-refresh has to
    // re-ask rather than redraw the list it already has.
    ref.invalidate(allFleetVehiclesProvider);
    ref.invalidate(unreadNotificationCountProvider);
    ref.invalidate(businessContactProvider);
    await ref.read(authControllerProvider.notifier).refreshProfile();

    try {
      final place = await ref.read(currentPlaceProvider.future);
      if (!mounted) return;
      final draft = ref.read(bookingDraftProvider);
      if (draft.pickup == null &&
          ServiceArea.isWithinRamanathapuramDistrict(place)) {
        ref.read(bookingDraftProvider.notifier).setPickup(place);
      }
    } on Object {
      // Handled by banner.
    }
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  void _handleSavedPlacesTap(Customer? customer) {
    final addresses = customer?.savedAddresses ?? const <SavedAddress>[];
    if (addresses.isEmpty) {
      context.push(AppRoutes.savedAddresses);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final appColors = sheetContext.appColors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageGutter,
              0,
              AppSpacing.pageGutter,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Saved Home & Office',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        context.push(AppRoutes.savedAddresses);
                      },
                      child: const Text('Manage'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ...addresses.map(
                  (address) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: appColors.homeSoftBlue,
                      child: Icon(
                        address.isHome
                            ? Icons.home_rounded
                            : address.isOffice
                            ? Icons.work_rounded
                            : Icons.bookmark_rounded,
                        color: appColors.homeBlue,
                        size: 20,
                      ),
                    ),
                    title: Text(address.label),
                    subtitle: Text(
                      address.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _useSavedAddress(address);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openHelpSheet() {
    showHelpGuideSheet(context);
  }

  void _openMoreSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageGutter,
              0,
              AppSpacing.pageGutter,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appearance', style: theme.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.sm),
                const ThemeModeSelector(),
                const SizedBox(height: AppSpacing.xl),
                Text('Quick Shortcuts', style: theme.textTheme.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Profile & Account'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push(AppRoutes.profile);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bookmark_outline_rounded),
                  title: const Text('Saved Addresses'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push(AppRoutes.savedAddresses);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_none_rounded),
                  title: const Text('Notifications'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.push(AppRoutes.notifications);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.directions_car_outlined),
                  title: const Text('Our Fleet & Categories'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openAvailableVehicles();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final customer = ref.watch(currentCustomerProvider);
    final draft = ref.watch(bookingDraftProvider);
    final locationState = ref.watch(currentPlaceProvider);
    final latestBooking = ref.watch(latestCreatedBookingProvider);
    final unreadCount = ref
        .watch(unreadNotificationCountProvider)
        .maybeWhen(data: (count) => count, orElse: () => 0);
    final businessName = ref
        .watch(businessContactProvider)
        .maybeWhen(data: (contact) => contact.businessName, orElse: () => null);

    // Keep the newly created booking card updated when admin confirms/assigns/pays.
    ref.listen(bookingUpdateStreamProvider, (previous, next) {
      final updated = next.value;
      final current = ref.read(latestCreatedBookingProvider);
      if (updated != null && current != null && updated.id == current.id) {
        ref.read(latestCreatedBookingProvider.notifier).state = updated;
      }
    });

    return HomeExitScope(
      builder: (context, requestExit) => Scaffold(
        backgroundColor: appColors.homeBackground,
        bottomNavigationBar: HomeBottomNav(
          activeTab: BottomNavTab.home,
          onTapHome: _scrollToTop,
          onTapBookings: () => context.push(AppRoutes.bookings),
          onTapSupport: () => context.push(AppRoutes.support),
          onTapHelp: _openHelpSheet,
        ),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: HomeHeader(
                    customer: customer,
                    businessName: businessName,
                    unreadCount: unreadCount,
                    onTapNotifications: () =>
                        context.push(AppRoutes.notifications),
                    onTapProfile: () => context.push(AppRoutes.profile),
                    onExit: Theme.of(context).platform == TargetPlatform.iOS
                        ? requestExit
                        : null,
                  ),
                ),
                // 1. The promotional carousel, first under the header. It
                // carries its own horizontal gutter so the banner lines up
                // with the cards below it, and no top padding of its own:
                // the header already provides the separation.
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.pageGutter,
                      0,
                      AppSpacing.pageGutter,
                      0,
                    ),
                    child: HomePromoSlider(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageGutter,
                      AppSpacing.lg,
                      AppSpacing.pageGutter,
                      AppSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 2. Newly Created Booking Card (shown right after Confirm Booking)
                        if (latestBooking != null) ...[
                          _LatestBookingCard(
                            booking: latestBooking,
                            onTap: () => context.push(
                              AppRoutes.bookingDetailsFor(latestBooking.id),
                            ),
                            onDismiss: () =>
                                ref
                                        .read(
                                          latestCreatedBookingProvider.notifier,
                                        )
                                        .state =
                                    null,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        BookingInformationCard(
                          pickup: draft.pickup,
                          destination: draft.destination,
                          isLocating:
                              locationState.isLoading && draft.pickup == null,
                          onTapPickup: _choosePickup,
                          onTapLocateMe: _locateMe,
                          onTapDestination: _chooseDestination,
                          onSwap: draft.hasRoute
                              ? () {
                                  final swapped = ref
                                      .read(bookingDraftProvider.notifier)
                                      .swapPickupAndDestination();
                                  if (!swapped) {
                                    AppFeedback.showError(
                                      context,
                                      ServiceArea.outsideDistrictMessage,
                                    );
                                  }
                                }
                              : null,
                          onFindVehicles: _findVehicles,
                        ),

                        locationState.when(
                          loading: () => const SizedBox.shrink(),
                          data: (_) => const SizedBox.shrink(),
                          error: (error, _) => Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: _LocationErrorBanner(error: error),
                          ),
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // 4. Quick Actions Row
                        QuickActionsRow(
                          onSavedPlaces: () => _handleSavedPlacesTap(customer),
                          onBookings: () => context.push(AppRoutes.bookings),
                          onSupport: () => context.push(AppRoutes.support),
                          onFleet: _openAvailableVehicles,
                          onViewAll: _openMoreSheet,
                        ),

                        const SizedBox(height: AppSpacing.lg),

                        // 5. Available vehicles ready to browse and book
                        // directly from the homepage.
                        AvailableVehiclesSection(
                          onTapViewAll: _openAvailableVehicles,
                          onTapVehicle: (vehicle) => context.push(
                            AppRoutes.vehicleDetailsFor(vehicle.id),
                          ),
                        ),
                      ],
                    ),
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

/// Highlighted card displaying the newly created booking on the Home screen.
/// Tapping navigates directly to the Booking Details page.
class _LatestBookingCard extends StatelessWidget {
  const _LatestBookingCard({
    required this.booking,
    required this.onTap,
    required this.onDismiss,
  });

  final Booking booking;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: appColors.homeBlue.withValues(alpha: 0.35),
              width: 1.4,
            ),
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
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: appColors.homeNavy,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Text(
                        booking.bookingCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(status: booking.status, compact: true),
                  const Spacer(),
                  IconButton(
                    onPressed: onDismiss,
                    tooltip: 'Dismiss',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minHeight: 28,
                      minWidth: 28,
                    ),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              RouteSummary(
                dense: true,
                pickupAddress: booking.pickup.address,
                destinationAddress: booking.destination.address,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.directions_car_filled_rounded,
                    size: 15,
                    color: appColors.homeNavy,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      booking.vehicle?.name ?? booking.vehicleTypeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: appColors.homeNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (booking.status.isUpcoming &&
                      (booking.vehicle?.registrationNumber ?? '')
                          .isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '|',
                        style: TextStyle(color: theme.colorScheme.outline),
                      ),
                    ),
                    Icon(
                      Icons.confirmation_number_rounded,
                      size: 14,
                      color: appColors.homeBlue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      booking.vehicle!.registrationNumber!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: appColors.homeNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  PaymentStatusChip(status: booking.paymentStatus),
                  const SizedBox(width: 8),
                  if (booking.displayFare != null)
                    Flexible(
                      child: Text(
                        Formatters.money(
                          booking.displayFare,
                          symbol: booking.currencySymbol,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: appColors.homeNavy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'View Booking Details',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: appColors.homeBlue,
                        fontWeight: FontWeight.w700,
                      ),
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
        ),
      ),
    );
  }
}

class _LocationErrorBanner extends ConsumerWidget {
  const _LocationErrorBanner({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationError = error is LocationException
        ? error as LocationException
        : null;

    final message =
        locationError?.message ??
        'We could not read your location. Set your pickup manually.';

    String? actionLabel;
    VoidCallback? onAction;

    if (locationError?.requiresSettings ?? false) {
      actionLabel = 'Open settings';
      onAction = () => ref.read(locationServiceProvider).openSettings();
    } else if (locationError?.failure == LocationFailure.serviceDisabled) {
      actionLabel = 'Turn on location';
      onAction = () => ref.read(locationServiceProvider).openLocationSettings();
    } else if (locationError?.isRetryable ?? true) {
      actionLabel = 'Try again';
      onAction = () => ref.invalidate(currentPlaceProvider);
    }

    return AppBanner(
      icon: Icons.location_off_rounded,
      accent: AppColors.warning,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
