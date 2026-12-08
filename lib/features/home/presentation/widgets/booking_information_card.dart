import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/place.dart';
import '../../../../shared/widgets/feedback.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../booking_confirmation/providers/booking_draft_controller.dart';

/// Unified booking card on the Home screen:
/// From (Pickup) and To (Drop) locations, Start Date and Return
/// Date (defaulting to today), full-width Pick Up Time, and "Search Vehicles".
class BookingInformationCard extends ConsumerStatefulWidget {
  const BookingInformationCard({
    super.key,
    required this.onFindVehicles,
    this.pickup,
    this.destination,
    this.isLocating = false,
    this.onTapPickup,
    this.onTapLocateMe,
    this.onTapDestination,
    this.onSwap,
  });

  final VoidCallback onFindVehicles;
  final Place? pickup;
  final Place? destination;
  final bool isLocating;
  final VoidCallback? onTapPickup;
  final VoidCallback? onTapLocateMe;
  final VoidCallback? onTapDestination;
  final VoidCallback? onSwap;

  /// How far ahead a hire may be booked, mirroring `HIRE_LIMITS` on the server.
  static const int maxAdvanceDays = 365;
  static const int maxHireDays = 90;
  static const Duration pickupBuffer = Duration(minutes: 30);

  /// Uses 09:00 for future dates, but never leaves today's pickup in the past.
  static DateTime pickupStartAtForDate(DateTime date, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final start = DateTime(date.year, date.month, date.day, 9);
    final isToday =
        date.year == current.year &&
        date.month == current.month &&
        date.day == current.day;

    if (isToday && !start.isAfter(current.add(pickupBuffer))) {
      return current.add(pickupBuffer);
    }

    return start;
  }

  static DateTime pickupDateTimeForTime(DateTime date, TimeOfDay time) =>
      DateTime(date.year, date.month, date.day, time.hour, time.minute);

  @override
  ConsumerState<BookingInformationCard> createState() =>
      _BookingInformationCardState();
}

class _BookingInformationCardState
    extends ConsumerState<BookingInformationCard> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final draft = ref.watch(bookingDraftProvider);
    final effectivePickup = widget.pickup ?? draft.pickup;
    final effectiveDestination = widget.destination ?? draft.destination;
    final today = DateTime.now();

    final pickupText = widget.isLocating && effectivePickup == null
        ? 'Finding your location...'
        : (effectivePickup?.shortAddress ?? 'Select pickup location');

    final dropText =
        effectiveDestination?.shortAddress ?? 'Select drop location';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.sheet),
        border: Border.all(color: theme.colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(
                  Icons.route_rounded,
                  color: theme.colorScheme.onSecondaryContainer,
                  size: 21,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Plan your trip',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _CardInputTile(
            icon: Icons.location_on_rounded,
            label: 'From (Pickup Location)',
            value: pickupText,
            onTap: widget.onTapPickup ?? () {},
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onTapLocateMe != null)
                  IconButton(
                    onPressed: widget.onTapLocateMe,
                    tooltip: 'Use current GPS location',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minHeight: 28,
                      minWidth: 28,
                    ),
                    icon: widget.isLocating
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
                            size: 16,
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

          const SizedBox(height: 8),

          // 3. To (Drop Location)
          _CardInputTile(
            icon: Icons.flag_rounded,
            iconColor: AppColors.danger,
            label: 'To (Drop Location)',
            value: dropText,
            onTap: widget.onTapDestination ?? () {},
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.onSwap != null)
                  IconButton(
                    onPressed: widget.onSwap,
                    tooltip: 'Swap From and To',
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

          const SizedBox(height: 8),

          // 4. Start Date & Return Date side by side (Return Date defaults to today)
          Row(
            children: [
              Expanded(
                child: _CardInputTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Start Date',
                  value: Formatters.date(draft.startAt ?? today),
                  onTap: () => _pickStartDate(context, draft),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CardInputTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Return Date',
                  value: Formatters.date(draft.endAt ?? today),
                  onTap: () => _pickEndDate(context, draft),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // 5. Full-width Pick Up Time (Available Vehicles pill removed)
          _CardInputTile(
            icon: Icons.access_time_rounded,
            label: 'Pick Up Time',
            value: draft.startAt == null
                ? 'Select Time'
                : Formatters.time(draft.startAt),
            onTap: () => _pickStartTime(context, draft),
          ),

          const SizedBox(height: 12),

          // 6. Full-width "Search Vehicles" primary CTA
          PrimaryButton(
            label: 'Search Vehicles',
            icon: Icons.search_rounded,
            onPressed: widget.onFindVehicles,
          ),
        ],
      ),
    );
  }

  /// Sets the start, defaulting return date to the same day if none is set yet.
  void _setStart(DateTime date) {
    final notifier = ref.read(bookingDraftProvider.notifier);
    final draft = ref.read(bookingDraftProvider);
    final start = BookingInformationCard.pickupStartAtForDate(date);

    if (draft.startAt == null) {
      notifier.setPeriod(
        startAt: start,
        endAt: BookingDraftController.defaultEndAtForStart(start),
      );
      return;
    }

    notifier.setStartDate(start);
  }

  Future<void> _pickStartTime(BuildContext context, BookingDraft draft) async {
    var start = draft.startAt;
    if (start == null) {
      final now = DateTime.now();
      start = BookingInformationCard.pickupStartAtForDate(
        DateTime(now.year, now.month, now.day),
        now: now,
      );
      _setStart(start);
    }

    final picked = await showTimePicker(
      context: context,
      helpText: 'Select pickup time',
      initialTime: TimeOfDay.fromDateTime(start),
    );

    if (picked == null || !context.mounted) return;

    final updatedStart = BookingInformationCard.pickupDateTimeForTime(
      start,
      picked,
    );
    final now = DateTime.now();
    final isToday =
        updatedStart.year == now.year &&
        updatedStart.month == now.month &&
        updatedStart.day == now.day;
    if (isToday &&
        !updatedStart.isAfter(now.add(BookingInformationCard.pickupBuffer))) {
      AppFeedback.showInfo(
        context,
        'Choose a pickup time at least 30 minutes from now.',
      );
      return;
    }

    ref.read(bookingDraftProvider.notifier).setStartDate(updatedStart);
  }

  Future<void> _pickStartDate(BuildContext context, BookingDraft draft) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final previousStart = draft.startAt;
    final initialDate =
        previousStart == null ||
            DateUtils.dateOnly(previousStart).isBefore(today)
        ? today
        : DateUtils.dateOnly(previousStart);

    final picked = await showDatePicker(
      context: context,
      helpText: 'Select start date',
      initialDate: initialDate,
      firstDate: today,
      lastDate: today.add(
        const Duration(days: BookingInformationCard.maxAdvanceDays),
      ),
    );

    if (picked == null) return;

    _setStart(picked);
  }

  Future<void> _pickEndDate(BuildContext context, BookingDraft draft) async {
    var start = draft.startAt;
    if (start == null) {
      final now = DateTime.now();
      _setStart(DateTime(now.year, now.month, now.day));
      start = ref.read(bookingDraftProvider).startAt;
      if (start == null) return;
    }

    final earliest = DateTime(start.year, start.month, start.day);
    final latest = earliest.add(
      const Duration(days: BookingInformationCard.maxHireDays - 1),
    );

    final initial = draft.endAt != null && !draft.endAt!.isBefore(earliest)
        ? DateUtils.dateOnly(draft.endAt!)
        : earliest;

    final picked = await showDatePicker(
      context: context,
      helpText: 'Select return date',
      initialDate: initial,
      firstDate: earliest,
      lastDate: latest,
    );

    if (picked == null) return;

    ref.read(bookingDraftProvider.notifier).setEndDate(picked);
  }
}

class _CardInputTile extends StatelessWidget {
  const _CardInputTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.iconColor,
    this.trailing,
  });

  final IconData icon;
  final Color? iconColor;
  final String label;
  final String value;
  final VoidCallback onTap;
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: iconColor ?? appColors.homeBlue),
              const SizedBox(width: 9),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
