import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/booking_status.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/help_sheet.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../authentication/providers/auth_controller.dart';
import '../../booking_details/models/booking.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../home/presentation/widgets/promo_banner_carousel.dart';
import '../../home/presentation/widgets/safety_banner.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../realtime/socket_service.dart';
import '../providers/booking_history_providers.dart';

/// My Bookings: Upcoming, Completed, Cancelled (driver-assigned trips remain
/// under Upcoming until completed or cancelled).
class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen> {
  BookingTab _selectedTab = BookingTab.upcoming;

  Future<void> _refreshAll() async {
    await Future.wait(
      BookingTab.values.map(
        (tab) => ref.read(bookingListProvider(tab).notifier).refresh(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final customer = ref.watch(currentCustomerProvider);
    final unreadCount = ref
        .watch(unreadNotificationCountProvider)
        .maybeWhen(data: (count) => count, orElse: () => 0);

    // Pre-watch all 3 tab states so the segment counts stay live.
    final upcomingState = ref.watch(bookingListProvider(BookingTab.upcoming));
    final completedState = ref.watch(bookingListProvider(BookingTab.completed));
    final cancelledState = ref.watch(bookingListProvider(BookingTab.cancelled));

    final counts = <BookingTab, int>{
      BookingTab.upcoming: upcomingState.total,
      BookingTab.completed: completedState.total,
      BookingTab.cancelled: cancelledState.total,
    };

    // Refresh tabs when a booking changes status or payment status over socket.
    ref.listen(bookingUpdateStreamProvider, (previous, next) {
      if (next.value == null) return;
      _refreshAll();
    });

    return Scaffold(
      backgroundColor: appColors.homeBackground,
      bottomNavigationBar: HomeBottomNav(
        activeTab: BottomNavTab.bookings,
        onTapHome: () => context.go(AppRoutes.home),
        onTapBookings: _refreshAll,
        onTapSupport: () => context.push(AppRoutes.support),
        onTapHelp: () => showHelpGuideSheet(context),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _BookingsTopBar(
              initials: Formatters.initials(customer?.fullName),
              unreadCount: unreadCount,
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
              onTapNotifications: () => context.push(AppRoutes.notifications),
              onTapProfile: () => context.push(AppRoutes.profile),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                AppSpacing.xs,
                AppSpacing.pageGutter,
                AppSpacing.md,
              ),
              child: Column(
                children: [
                  const _BookingsTrustBanner(),
                  const SizedBox(height: AppSpacing.md),
                  _SegmentedTabBar(
                    selected: _selectedTab,
                    counts: counts,
                    onSelect: (tab) => setState(() => _selectedTab = tab),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _BookingTabView(
                key: ValueKey(_selectedTab),
                tab: _selectedTab,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingsTopBar extends StatelessWidget {
  const _BookingsTopBar({
    required this.initials,
    required this.unreadCount,
    required this.onBack,
    required this.onTapNotifications,
    required this.onTapProfile,
  });

  final String initials;
  final int unreadCount;
  final VoidCallback onBack;
  final VoidCallback onTapNotifications;
  final VoidCallback onTapProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, AppSpacing.sm, AppSpacing.pageGutter, AppSpacing.xs),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: Icon(
              Icons.arrow_back_rounded,
              color: appColors.homeNavy,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Bookings',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: appColors.homeNavy,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
                Text(
                  'Your Travel History',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onTapNotifications,
            tooltip: 'Notifications',
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  size: 27,
                  color: appColors.homeNavy,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 17,
                        minHeight: 17,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: AppColors.logoRed,
                        shape: unreadCount > 9
                            ? BoxShape.rectangle
                            : BoxShape.circle,
                        borderRadius: unreadCount > 9
                            ? BorderRadius.circular(AppRadius.pill)
                            : null,
                        border: Border.all(
                          color: theme.scaffoldBackgroundColor,
                          width: 1.5,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 2),
          InkWell(
            onTap: onTapProfile,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: appColors.homeBlue,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingsTrustBanner extends StatelessWidget {
  const _BookingsTrustBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final isDark = theme.brightness == Brightness.dark;
    final headlineColor = isDark ? Colors.white : AppColors.homeNavy;

    return Container(
      height: 110,
      decoration: BoxDecoration(
        gradient: appColors.heroBannerGradient,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : const Color(0xFFD2E2F6),
        ),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: PromoHighwayBackdropPainter(isDark: isDark),
            ),
          ),
          const Positioned(
            right: 6,
            bottom: 4,
            width: 146,
            height: 82,
            child: PromoSedanIllustration(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 138, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Safe Journey...',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: headlineColor.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Always with PP Travels',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: headlineColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Container(
                  height: 3,
                  width: 96,
                  decoration: BoxDecoration(
                    color: appColors.homeBlue,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabBar extends StatelessWidget {
  const _SegmentedTabBar({
    required this.selected,
    required this.counts,
    required this.onSelect,
  });

  final BookingTab selected;
  final Map<BookingTab, int> counts;
  final ValueChanged<BookingTab> onSelect;

  IconData _iconFor(BookingTab tab) {
    switch (tab) {
      case BookingTab.upcoming:
        return Icons.event_note_rounded;
      case BookingTab.completed:
        return Icons.check_circle_rounded;
      case BookingTab.cancelled:
        return Icons.block_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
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
        children: List.generate(BookingTab.values.length, (index) {
          final tab = BookingTab.values[index];
          final isSelected = tab == selected;
          final count = counts[tab] ?? 0;

          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(tab),
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? appColors.homeBlue : Colors.transparent,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _iconFor(tab),
                          size: 16,
                          color: isSelected ? Colors.white : appColors.homeNavy,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tab.label,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: isSelected
                                      ? Colors.white
                                      : appColors.homeNavy,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '($count)',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: isSelected
                                      ? Colors.white.withValues(alpha: 0.9)
                                      : theme.colorScheme.onSurfaceVariant,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    Positioned(
                      bottom: -6,
                      child: CustomPaint(
                        size: const Size(12, 6),
                        painter: _DownPointerPainter(color: appColors.homeBlue),
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _DownPointerPainter extends CustomPainter {
  const _DownPointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _DownPointerPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _BookingTabView extends ConsumerStatefulWidget {
  const _BookingTabView({super.key, required this.tab});

  final BookingTab tab;

  @override
  ConsumerState<_BookingTabView> createState() => _BookingTabViewState();
}

class _BookingTabViewState extends ConsumerState<_BookingTabView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      ref.read(bookingListProvider(widget.tab).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookingListProvider(widget.tab));
    final controller = ref.read(bookingListProvider(widget.tab).notifier);

    if (state.isLoading && state.items.isEmpty) {
      return const LoadingView();
    }

    if (state.error != null && state.items.isEmpty) {
      return ErrorView(error: state.error!, onRetry: controller.refresh);
    }

    if (state.isEmpty) {
      return RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            AppSpacing.xl,
            AppSpacing.pageGutter,
            AppSpacing.xl,
          ),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.40,
              child: EmptyView(
                icon: Icons.receipt_long_outlined,
                title: widget.tab.emptyTitle,
                message: widget.tab.emptyMessage,
                actionLabel:
                    widget.tab == BookingTab.upcoming ? 'Book a ride' : null,
                onAction: widget.tab == BookingTab.upcoming
                    ? () => context.go(AppRoutes.home)
                    : null,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SafetyBanner(),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: ListView.separated(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          4,
          AppSpacing.pageGutter,
          AppSpacing.xl,
        ),
        itemCount: state.items.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          if (index == state.items.length) {
            return Column(
              children: [
                _ListFooter(
                  isLoadingMore: state.isLoadingMore,
                  hasMore: state.hasMore,
                  total: state.total,
                  onLoadMore: controller.loadMore,
                ),
                const SafetyBanner(),
              ],
            );
          }

          final booking = state.items[index];
          return _BookingCard(
            booking: booking,
            isPast: widget.tab != BookingTab.upcoming,
            onTapDetails: () =>
                context.push(AppRoutes.bookingDetailsFor(booking.id)),
            onBookAgain: () => context.go(AppRoutes.home),
          );
        },
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.isPast,
    required this.onTapDetails,
    required this.onBookAgain,
  });

  final BookingSummary booking;
  final bool isPast;
  final VoidCallback onTapDetails;
  final VoidCallback onBookAgain;

  Future<void> _callDriver(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppFeedback.showError(context, 'No phone app available on this device.');
      }
    } on Object {
      if (context.mounted) AppFeedback.showError(context, 'Could not start a call.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final isDark = theme.brightness == Brightness.dark;
    final dateText = booking.isHire
        ? '${Formatters.date(booking.hireStartAt)} - ${Formatters.date(booking.hireEndAt)}'
        : Formatters.relativeDateTime(booking.scheduledAt ?? booking.createdAt);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTapDetails,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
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
          child: Stack(
            children: [
              // Subtle faint city skyline watermark on the right.
              Positioned(
                right: 0,
                top: 44,
                width: 110,
                height: 60,
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _CardWatermarkPainter(
                      color: appColors.homeBlue.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Booking Code pill + Date pill + Status chip
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? appColors.homeBlue : AppColors.homeNavy,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          booking.bookingCode,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: appColors.homeSoftBlue.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: appColors.homeBlue,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  dateText,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: appColors.homeNavy,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      StatusChip(status: booking.status, compact: true),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // 2. Route summary
                  RouteSummary(
                    dense: true,
                    pickupAddress: booking.pickupAddress,
                    destinationAddress: booking.destinationAddress,
                  ),

                  const SizedBox(height: 10),

                  // 3. Driver allocation pill (with phone number if assigned)
                  if (booking.isHire || booking.isDriverAllocated) ...[
                    _DriverStrip(
                      booking: booking,
                      onCallPhone: (phone) => _callDriver(context, phone),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // 4. Vehicle, plate & fare row
                  Row(
                    children: [
                      Icon(
                        Icons.directions_car_filled_rounded,
                        size: 16,
                        color: appColors.homeNavy,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          booking.vehicleName ?? booking.vehicleTypeName,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: appColors.homeNavy,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if ((booking.registrationNumber ?? '').isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '|',
                            style: TextStyle(color: theme.colorScheme.outline),
                          ),
                        ),
                        Icon(
                          Icons.confirmation_number_rounded,
                          size: 15,
                          color: appColors.homeBlue,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          booking.registrationNumber!,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: appColors.homeNavy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ] else if (booking.distanceKm > 0) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '|',
                            style: TextStyle(color: theme.colorScheme.outline),
                          ),
                        ),
                        Text(
                          Formatters.distance(booking.distanceKm),
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            Formatters.money(
                              booking.displayFare,
                              symbol: booking.currencySymbol,
                            ),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: appColors.homeNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                booking.paymentStatus.isSettled
                                    ? 'Paid'
                                    : booking.paymentStatus.displayLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: booking.paymentStatus.isSettled
                                      ? AppColors.success
                                      : booking.paymentStatus.color,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                              if (booking.paymentStatus.isSettled) ...[
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 12,
                                  color: AppColors.success,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // 5. Bottom action buttons matching screenshot
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onTapDetails,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(40),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            side: BorderSide(
                              color: appColors.homeBlue.withValues(alpha: 0.45),
                            ),
                            foregroundColor: appColors.homeNavy,
                          ),
                          icon: Icon(
                            isPast
                                ? Icons.receipt_long_outlined
                                : Icons.visibility_outlined,
                            size: 16,
                            color: appColors.homeBlue,
                          ),
                          label: Text(
                            isPast ? 'View Details' : 'View Details',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: isPast ? onBookAgain : onTapDetails,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(40),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            backgroundColor:
                                isDark ? appColors.homeBlue : AppColors.homeNavy,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                          ),
                          icon: Icon(
                            isPast
                                ? Icons.refresh_rounded
                                : Icons.share_location_rounded,
                            size: 16,
                          ),
                          label: Text(
                            isPast ? 'Book Again' : 'Track Booking',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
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

class _DriverStrip extends StatelessWidget {
  const _DriverStrip({
    required this.booking,
    required this.onCallPhone,
  });

  final BookingSummary booking;
  final ValueChanged<String> onCallPhone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final hasDriver =
        booking.isDriverAllocated && (booking.driverName ?? '').isNotEmpty;
    final hasPhone = hasDriver && (booking.driverPhone ?? '').isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: appColors.homeSoftBlue.withValues(alpha: 0.60),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(
            hasDriver ? Icons.person_rounded : Icons.person_search_rounded,
            size: 16,
            color: appColors.homeNavy,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              hasDriver
                  ? 'Driver: ${booking.driverName}'
                  : 'Driver not allocated yet',
              style: theme.textTheme.labelMedium?.copyWith(
                color: appColors.homeNavy,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (hasPhone) ...[
            Container(
              height: 16,
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: appColors.homeNavy.withValues(alpha: 0.2),
            ),
            InkWell(
              onTap: () => onCallPhone(booking.driverPhone!),
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.call_rounded,
                    size: 14,
                    color: appColors.homeBlue,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    Formatters.phone(booking.driverPhone),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: appColors.homeNavy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CardWatermarkPainter extends CustomPainter {
  const _CardWatermarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = color;

    final path = Path()
      ..moveTo(w * 0.10, h)
      ..lineTo(w * 0.10, h * 0.65)
      ..lineTo(w * 0.24, h * 0.65)
      ..lineTo(w * 0.24, h * 0.30)
      ..lineTo(w * 0.38, h * 0.30)
      ..lineTo(w * 0.38, h * 0.50)
      ..lineTo(w * 0.50, h * 0.50)
      ..lineTo(w * 0.50, h * 0.15)
      ..lineTo(w * 0.66, h * 0.15)
      ..lineTo(w * 0.66, h * 0.45)
      ..lineTo(w * 0.80, h * 0.45)
      ..lineTo(w * 0.80, h * 0.28)
      ..lineTo(w * 0.94, h * 0.28)
      ..lineTo(w * 0.94, h)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CardWatermarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({
    required this.isLoadingMore,
    required this.hasMore,
    required this.total,
    required this.onLoadMore,
  });

  final bool isLoadingMore;
  final bool hasMore;
  final int total;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Center(
          child: SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
        ),
      );
    }

    if (hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(
          child: TextButton.icon(
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more_rounded, size: 18),
            label: const Text('Load more'),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Center(
        child: Text(
          total == 1 ? '1 booking' : '$total bookings',
          style: theme.textTheme.labelSmall,
        ),
      ),
    );
  }
}
