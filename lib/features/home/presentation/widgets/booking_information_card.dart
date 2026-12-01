import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/feedback.dart';
import '../../../booking_confirmation/providers/booking_draft_controller.dart';

/// Booking Information: when the customer wants the vehicle.
///
/// Matches the clean card layout with Date & Time selector tiles, quick-pick
/// pills (Today / Tomorrow / This Weekend), optional return date adjustment for
/// multi-day hires, and the gradient "Find Available Vehicles" CTA button.
class BookingInformationCard extends ConsumerWidget {
  const BookingInformationCard({
    super.key,
    required this.onFindVehicles,
  });

  final VoidCallback onFindVehicles;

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
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final draft = ref.watch(bookingDraftProvider);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
        boxShadow: [
          BoxShadow(
            color: appColors.cardElevationShadow,
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: Calendar icon + Title + Quick Booking badge
          Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                size: 20,
                color: appColors.accentPink,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Booking Information',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                Icons.bolt_rounded,
                size: 15,
                color: appColors.accentPink,
              ),
              const SizedBox(width: 2),
              Text(
                draft.hasPeriod
                    ? (draft.days == 1 ? '1 day' : '${draft.days} days')
                    : 'Quick Booking',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: appColors.accentPink,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            draft.hasPeriod
                ? 'Showing vehicles free from ${Formatters.date(draft.startAt)} to ${Formatters.date(draft.endAt)}.'
                : 'Choose the date and time, and we\u2019ll show you what\u2019s free.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md + 2),

          // Select Date & Select Time side-by-side tiles
          Row(
            children: [
              Expanded(
                child: _SelectorTile(
                  icon: Icons.calendar_today_rounded,
                  iconColor: AppColors.accentBlue,
                  label: 'Select Date',
                  value: draft.startAt == null
                      ? 'Choose Date'
                      : Formatters.date(draft.startAt),
                  onTap: () => _pickStartDate(context, ref, draft),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SelectorTile(
                  icon: Icons.access_time_filled_rounded,
                  iconColor: AppColors.accentBlue,
                  label: 'Select Time',
                  value: draft.startAt == null
                      ? 'Choose Time'
                      : Formatters.time(draft.startAt),
                  onTap: () => _pickStartTime(context, ref, draft),
                ),
              ),
            ],
          ),

          // Return date row (shown once a booking date is chosen so multi-day
          // hires remain adjustable).
          if (draft.startAt != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: () => _pickEndDate(context, ref, draft),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: theme.colorScheme.outline),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_repeat_rounded,
                      size: 18,
                      color: appColors.accentPink,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Return Date: ',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        Formatters.date(draft.endAt),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.md + 2),

          // Quick-pick pills: Today | Tomorrow | This Weekend
          _QuickDateRow(
            selectedStart: draft.startAt,
            onPick: (date) => _setStart(ref, date),
          ),

          const SizedBox(height: AppSpacing.md + 2),

          // Full-width gradient CTA button
          _GradientFindButton(onPressed: onFindVehicles),
        ],
      ),
    );
  }

  /// Sets the start, and the end a day later if there is none yet.
  void _setStart(WidgetRef ref, DateTime date) {
    final notifier = ref.read(bookingDraftProvider.notifier);
    final draft = ref.read(bookingDraftProvider);
    final start = pickupStartAtForDate(date);

    if (draft.startAt == null) {
      notifier.setPeriod(
        startAt: start,
        endAt: start.add(const Duration(days: 1)),
      );
      return;
    }

    notifier.setStartDate(start);
  }

  Future<void> _pickStartTime(
    BuildContext context,
    WidgetRef ref,
    BookingDraft draft,
  ) async {
    var start = draft.startAt;
    if (start == null) {
      final now = DateTime.now();
      start = pickupStartAtForDate(DateTime(now.year, now.month, now.day), now: now);
      _setStart(ref, start);
    }

    final picked = await showTimePicker(
      context: context,
      helpText: 'Select pickup time',
      initialTime: TimeOfDay.fromDateTime(start),
    );

    if (picked == null || !context.mounted) return;

    final updatedStart = pickupDateTimeForTime(start, picked);
    final now = DateTime.now();
    final isToday =
        updatedStart.year == now.year &&
        updatedStart.month == now.month &&
        updatedStart.day == now.day;
    if (isToday && !updatedStart.isAfter(now.add(pickupBuffer))) {
      AppFeedback.showInfo(
        context,
        'Choose a pickup time at least 30 minutes from now.',
      );
      return;
    }

    ref.read(bookingDraftProvider.notifier).setStartDate(updatedStart);
  }

  Future<void> _pickStartDate(
    BuildContext context,
    WidgetRef ref,
    BookingDraft draft,
  ) async {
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
      helpText: 'Select your booking date',
      initialDate: initialDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: maxAdvanceDays)),
    );

    if (picked == null) return;

    final hadPeriod = draft.hasPeriod;
    _setStart(ref, picked);

    if (!hadPeriod && context.mounted) {
      AppFeedback.showInfo(
        context,
        'Booking date set. Adjust Return Date if you need the vehicle longer.',
      );
    }
  }

  Future<void> _pickEndDate(
    BuildContext context,
    WidgetRef ref,
    BookingDraft draft,
  ) async {
    final start = draft.startAt;
    if (start == null) return;

    final earliest = DateTime(
      start.year,
      start.month,
      start.day,
    ).add(const Duration(days: 1));
    final latest = earliest.add(const Duration(days: maxHireDays - 1));

    final initial = draft.endAt != null && !draft.endAt!.isBefore(earliest)
        ? draft.endAt!
        : earliest;

    final picked = await showDatePicker(
      context: context,
      helpText: 'Select your return date',
      initialDate: initial,
      firstDate: earliest,
      lastDate: latest,
    );

    if (picked == null) return;

    ref
        .read(bookingDraftProvider.notifier)
        .setEndDate(DateTime(picked.year, picked.month, picked.day, 9));
  }
}

class _SelectorTile extends StatelessWidget {
  const _SelectorTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.md + 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md + 2),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md + 2),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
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
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickDateRow extends StatelessWidget {
  const _QuickDateRow({
    required this.selectedStart,
    required this.onPick,
  });

  final DateTime? selectedStart;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);
    final tomorrow = today.add(const Duration(days: 1));
    final saturday = today.add(
      Duration(days: (DateTime.saturday - today.weekday) % 7),
    );

    final options = <({String label, DateTime date})>[
      (label: 'Today', date: today),
      (label: 'Tomorrow', date: tomorrow),
      (label: 'This Weekend', date: saturday),
    ];

    final selectedDateOnly =
        selectedStart == null ? null : DateUtils.dateOnly(selectedStart!);

    return Row(
      children: List.generate(options.length, (index) {
        final option = options[index];
        final isSelected = selectedDateOnly != null &&
            selectedDateOnly == DateUtils.dateOnly(option.date);

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == options.length - 1 ? 0 : 8),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: InkWell(
                onTap: () => onPick(option.date),
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: isSelected ? AppColors.chipSelectedGradient : null,
                    color: isSelected
                        ? null
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: isSelected
                          ? Colors.transparent
                          : theme.colorScheme.outline,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.logoPink.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: isSelected
                            ? Colors.white
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          option.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isSelected
                                ? Colors.white
                                : theme.colorScheme.onSurface,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                            fontSize: 11.5,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _GradientFindButton extends StatelessWidget {
  const _GradientFindButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.md + 2),
      child: Ink(
        decoration: BoxDecoration(
          gradient: AppColors.ctaGradient,
          borderRadius: BorderRadius.circular(AppRadius.md + 2),
          boxShadow: [
            BoxShadow(
              color: AppColors.logoPink.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md + 2),
          child: SizedBox(
            height: 52,
            width: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.directions_car_filled_rounded,
                  size: 20,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(
                  'Find Available Vehicles',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
