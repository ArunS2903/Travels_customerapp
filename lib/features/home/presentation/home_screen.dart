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
import '../../../shared/widgets/theme_mode_selector.dart';
import '../../authentication/models/customer.dart';
import '../../authentication/providers/auth_controller.dart';
import '../../booking_confirmation/providers/booking_draft_controller.dart';
import '../../location/data/location_service.dart';
import '../../location/presentation/place_search_screen.dart';
import '../../location/providers/location_providers.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../vehicle_selection/providers/vehicle_providers.dart';
import 'widgets/booking_information_card.dart';
import 'widgets/home_bottom_nav.dart';
import 'widgets/home_header.dart';
import 'widgets/location_selector_bar.dart';
import 'widgets/promo_banner_carousel.dart';
import 'widgets/quick_actions_row.dart';
import 'widgets/recent_destinations_section.dart';
import 'widgets/safety_banner.dart';
import 'widgets/vehicle_category_strip.dart';

/// The home screen: greeting header, promo banner carousel, pickup location bar,
/// quick booking card, quick actions, recent destinations, safety banner, and
/// bottom navigation.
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
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _seedPickupFromLocation(),
    );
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
    _continueIfReady(requireRoute: true);
  }

  /// Validates the selected booking period and navigates to available vehicles.
  void _findVehicles() => _continueIfReady(quiet: false, requireRoute: false);

  void _continueIfReady({bool quiet = true, bool requireRoute = false}) {
    var draft = ref.read(bookingDraftProvider);

    if (!draft.hasPeriod) {
      if (!quiet) {
        AppFeedback.showInfo(
          context,
          'Choose your booking date to see available vehicles.',
        );
      }
      return;
    }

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
      draft = ref.read(bookingDraftProvider);
      AppFeedback.showInfo(
        context,
        'Today\u2019s pickup time has passed. We updated it to ${Formatters.time(updatedStart)}.',
      );
    }

    if (requireRoute && !draft.hasRoute) {
      if (!quiet) {
        AppFeedback.showInfo(
          context,
          'Set your pickup and drop locations to continue.',
        );
      }
      return;
    }

    if (draft.hasRoute && !draft.isReadyToSearch) {
      AppFeedback.showInfo(
        context,
        'Your pickup and drop are the same place. Choose a different drop location.',
      );
      return;
    }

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
    if (!draft.hasPeriod) {
      AppFeedback.showSuccess(
        context,
        'Drop set to ${address.label}. Pick a date to find vehicles.',
      );
      return;
    }
    _continueIfReady(requireRoute: false);
  }

  Future<void> _refresh() async {
    ref.invalidate(currentPlaceProvider);
    ref.invalidate(vehicleTypesProvider);
    ref.invalidate(unreadNotificationCountProvider);
    await ref.read(authControllerProvider.notifier).refreshProfile();

    try {
      final place = await ref.read(currentPlaceProvider.future);
      if (!mounted) return;
      final draft = ref.read(bookingDraftProvider);
      if (draft.pickup == null) {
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
                      backgroundColor: AppColors.accentBlue.withValues(alpha: 0.14),
                      child: Icon(
                        address.isHome
                            ? Icons.home_rounded
                            : address.isOffice
                                ? Icons.work_rounded
                                : Icons.bookmark_rounded,
                        color: AppColors.accentBlue,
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

  void _openFleetAndOffersSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
                    Icon(
                      Icons.local_offer_rounded,
                      size: 20,
                      color: appColors.accentPink,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Fleet Rates & Offers',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Transparent daily & per-km rates across our verified fleet.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                const VehicleCategoryStrip(),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: appColors.safetyBannerGradient,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.card_giftcard_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Book multi-day outstation trips with zero hidden driver fees.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openSafetySheet() {
    showModalBottomSheet<void>(
      context: context,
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
                Text(
                  'Your safety is our priority',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Every ride with PP Travels & Cab includes verified drivers, inspected vehicles, and real-time trip updates.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                const _SafetyPoint(
                  icon: Icons.verified_user_rounded,
                  title: 'Verified drivers & clean vehicles',
                  subtitle: 'Every vehicle and driver is screened and maintained regularly.',
                ),
                const SizedBox(height: AppSpacing.md),
                const _SafetyPoint(
                  icon: Icons.route_rounded,
                  title: 'Live booking & trip updates',
                  subtitle: 'Track driver allocation, arrival, and trip progress in real time.',
                ),
                const SizedBox(height: AppSpacing.md),
                const _SafetyPoint(
                  icon: Icons.support_agent_rounded,
                  title: 'Direct operator support',
                  subtitle: 'Reach our support team directly whenever you need help.',
                ),
              ],
            ),
          ),
        );
      },
    );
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
                Text(
                  'Appearance',
                  style: theme.textTheme.labelMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                const ThemeModeSelector(),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Quick Shortcuts',
                  style: theme.textTheme.labelMedium,
                ),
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
                    _openFleetAndOffersSheet();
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
    final customer = ref.watch(currentCustomerProvider);
    final draft = ref.watch(bookingDraftProvider);
    final locationState = ref.watch(currentPlaceProvider);
    final recents = ref.watch(prefsStoreProvider).recentDestinations;
    final unreadCount = ref
        .watch(unreadNotificationCountProvider)
        .maybeWhen(data: (count) => count, orElse: () => 0);
    final businessName = ref
        .watch(businessContactProvider)
        .maybeWhen(data: (contact) => contact.businessName, orElse: () => null);

    return Scaffold(
      bottomNavigationBar: HomeBottomNav(
        onTapHome: _scrollToTop,
        onTapBookings: () => context.push(AppRoutes.bookings),
        onTapSupport: () => context.push(AppRoutes.support),
        onTapMore: _openMoreSheet,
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
                  onTapNotifications: () => context.push(AppRoutes.notifications),
                  onTapProfile: () => context.push(AppRoutes.profile),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.md,
                    AppSpacing.pageGutter,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Promo Banner Carousel
                      PromoBannerCarousel(
                        onExplore: () {
                          if (draft.hasPeriod) {
                            _findVehicles();
                          } else {
                            _openFleetAndOffersSheet();
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.md + 2),

                      // 2. Current Location + GPS Re-center Button
                      LocationSelectorBar(
                        pickup: draft.pickup,
                        destination: draft.destination,
                        isLocating: locationState.isLoading && draft.pickup == null,
                        onTapPickup: _choosePickup,
                        onTapLocateMe: _locateMe,
                        onTapDestination: _chooseDestination,
                        onSwap: draft.hasRoute
                            ? () => ref
                                  .read(bookingDraftProvider.notifier)
                                  .swapPickupAndDestination()
                            : null,
                      ),

                      locationState.when(
                        loading: () => const SizedBox.shrink(),
                        data: (_) => const SizedBox.shrink(),
                        error: (error, _) => Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.md),
                          child: _LocationErrorBanner(error: error),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.md + 2),

                      // 3. Booking Information Card
                      BookingInformationCard(onFindVehicles: _findVehicles),

                      const SizedBox(height: AppSpacing.lg + 2),

                      // 4. Quick Actions Row
                      QuickActionsRow(
                        onSavedPlaces: () => _handleSavedPlacesTap(customer),
                        onBookings: () => context.push(AppRoutes.bookings),
                        onSupport: () => context.push(AppRoutes.support),
                        onOffers: _openFleetAndOffersSheet,
                        onViewAll: _openMoreSheet,
                      ),

                      const SizedBox(height: AppSpacing.lg + 2),

                      // 5. Recent Destinations Section
                      RecentDestinationsSection(
                        recents: recents,
                        onSelect: (place) {
                          ref
                              .read(bookingDraftProvider.notifier)
                              .setDestination(place);
                          if (draft.hasPeriod) {
                            _continueIfReady(requireRoute: false);
                          } else {
                            AppFeedback.showSuccess(
                              context,
                              'Drop set to ${place.shortAddress}. Pick a date above to continue.',
                            );
                          }
                        },
                        onSearchDestination: _chooseDestination,
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // 6. Safety Priority Banner
                      SafetyBanner(onTap: _openSafetySheet),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafetyPoint extends StatelessWidget {
  const _SafetyPoint({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 36,
          width: 36,
          decoration: BoxDecoration(
            color: appColors.accentPink.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: appColors.accentPink),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Explains a location failure and offers the one action that can fix it.
class _LocationErrorBanner extends ConsumerWidget {
  const _LocationErrorBanner({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationError =
        error is LocationException ? error as LocationException : null;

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
