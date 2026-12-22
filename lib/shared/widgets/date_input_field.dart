import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../features/booking_confirmation/providers/booking_draft_controller.dart';
import 'feedback.dart';

/// Shared schedule limits and helpers for hire date/time selection.
class HireScheduleRules {
  const HireScheduleRules._();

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
}

/// Formats numeric input as `DD/MM/YYYY`, automatically inserting `/`
/// separators as the customer types.
class DateSlashInputFormatter extends TextInputFormatter {
  const DateSlashInputFormatter();

  static final RegExp _nonDigits = RegExp(r'\D');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final oldDigits = oldValue.text.replaceAll(_nonDigits, '');
    var newDigits = newValue.text.replaceAll(_nonDigits, '');

    if (newDigits.length > 8) {
      newDigits = newDigits.substring(0, 8);
    }

    // Allow backspacing past an auto-inserted trailing slash cleanly without
    // immediately re-inserting it.
    final isDeletingTrailingSlash =
        newValue.text.length < oldValue.text.length &&
        oldValue.text.endsWith('/') &&
        newDigits == oldDigits;

    if (isDeletingTrailingSlash) {
      return TextEditingValue(
        text: newDigits.length == 4
            ? '${newDigits.substring(0, 2)}/${newDigits.substring(2)}'
            : newDigits,
        selection: TextSelection.collapsed(
          offset: newDigits.length == 4 ? 5 : newDigits.length,
        ),
      );
    }

    final isAddingDigits = newDigits.length > oldDigits.length;
    final formatted = _formatDigits(
      newDigits,
      insertTrailingSlash: isAddingDigits,
    );

    final rawCursor = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCursor = newValue.text
        .substring(0, rawCursor)
        .replaceAll(_nonDigits, '')
        .length
        .clamp(0, newDigits.length);

    final cursorOffset = _offsetForDigitCount(
      formatted,
      digitsBeforeCursor,
      movePastSlash:
          isAddingDigits &&
          (digitsBeforeCursor == 2 || digitsBeforeCursor == 4) &&
          rawCursor == newValue.text.length,
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  static String _formatDigits(
    String digits, {
    required bool insertTrailingSlash,
  }) {
    if (digits.isEmpty) return '';
    if (digits.length == 1) return digits;
    if (digits.length == 2) {
      return insertTrailingSlash ? '$digits/' : digits;
    }
    if (digits.length == 3) {
      return '${digits.substring(0, 2)}/${digits.substring(2)}';
    }
    if (digits.length == 4) {
      final ddmm = '${digits.substring(0, 2)}/${digits.substring(2, 4)}';
      return insertTrailingSlash ? '$ddmm/' : ddmm;
    }
    return '${digits.substring(0, 2)}/${digits.substring(2, 4)}/${digits.substring(4)}';
  }

  static int _offsetForDigitCount(
    String formatted,
    int digitCount, {
    required bool movePastSlash,
  }) {
    if (digitCount == 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted[i] != '/') {
        seen++;
        if (seen == digitCount) {
          var pos = i + 1;
          if (movePastSlash && pos < formatted.length && formatted[pos] == '/') {
            pos++;
          }
          return pos;
        }
      }
    }
    return formatted.length;
  }

  /// Strictly parses a `DD/MM/YYYY` string, rejecting calendar overflows like
  /// `31/02/2026`.
  static DateTime? parseStrict(String text) {
    final trimmed = text.trim();
    if (!RegExp(r'^\d{2}/\d{2}/\d{4}$').hasMatch(trimmed)) return null;

    final parts = trimmed.split('/');
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (year < 1900 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }

    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }
}

/// An inline editable `DD/MM/YYYY` date field paired with a calendar picker
/// button, matching the trip planning card tile style.
class DateInputTile extends StatelessWidget {
  const DateInputTile({
    super.key,
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onTapCalendar,
    this.errorText,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onTapCalendar;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final hasError = errorText != null && errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.65,
            ),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: hasError ? AppColors.danger : theme.colorScheme.outline,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        color: hasError
                            ? AppColors.danger
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    TextField(
                      controller: controller,
                      focusNode: focusNode,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [DateSlashInputFormatter()],
                      onChanged: onChanged,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        hintText: 'DD/MM/YYYY',
                        hintStyle: theme.textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onTapCalendar,
                tooltip: 'Select $label',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minHeight: 28, minWidth: 28),
                icon: Icon(
                  Icons.calendar_today_outlined,
                  size: 17,
                  color: hasError ? AppColors.danger : appColors.homeBlue,
                ),
              ),
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 3, left: 4),
            child: Text(
              errorText!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.danger,
                fontSize: 10.5,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

/// Side-by-side Start Date & Return Date inputs synchronized with
/// [bookingDraftProvider], supporting both manual `DD/MM/YYYY` entry with
/// automatic `/` formatting and calendar picking.
class BookingDateRangeInputs extends ConsumerStatefulWidget {
  const BookingDateRangeInputs({super.key});

  @override
  ConsumerState<BookingDateRangeInputs> createState() =>
      BookingDateRangeInputsState();
}

class BookingDateRangeInputsState
    extends ConsumerState<BookingDateRangeInputs> {
  late final TextEditingController _startController;
  late final TextEditingController _endController;
  final _startFocus = FocusNode();
  final _endFocus = FocusNode();
  String? _startError;
  String? _endError;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(bookingDraftProvider);
    final today = DateTime.now();
    _startController = TextEditingController(
      text: Formatters.inputDate(draft.startAt ?? today),
    );
    _endController = TextEditingController(
      text: Formatters.inputDate(draft.endAt ?? today),
    );
    _startFocus.addListener(_onStartFocusChange);
    _endFocus.addListener(_onEndFocusChange);
  }

  @override
  void dispose() {
    _startFocus.removeListener(_onStartFocusChange);
    _endFocus.removeListener(_onEndFocusChange);
    _startFocus.dispose();
    _endFocus.dispose();
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  void _onStartFocusChange() {
    if (!_startFocus.hasFocus && _startController.text.trim().isEmpty) {
      final draft = ref.read(bookingDraftProvider);
      _startController.text = Formatters.inputDate(
        draft.startAt ?? DateTime.now(),
      );
      if (mounted) setState(() => _startError = null);
    }
  }

  void _onEndFocusChange() {
    if (!_endFocus.hasFocus && _endController.text.trim().isEmpty) {
      final draft = ref.read(bookingDraftProvider);
      _endController.text = Formatters.inputDate(
        draft.endAt ?? draft.startAt ?? DateTime.now(),
      );
      if (mounted) setState(() => _endError = null);
    }
  }

  void _syncControllersFromDraft(BookingDraft next) {
    final today = DateTime.now();
    final expectedStart = Formatters.inputDate(next.startAt ?? today);
    if (!_startFocus.hasFocus && _startController.text != expectedStart) {
      _startController.text = expectedStart;
      _startError = null;
    }
    final expectedEnd = Formatters.inputDate(next.endAt ?? today);
    if (!_endFocus.hasFocus && _endController.text != expectedEnd) {
      _endController.text = expectedEnd;
      _endError = null;
    }
  }

  void _setStart(DateTime date) {
    final notifier = ref.read(bookingDraftProvider.notifier);
    final draft = ref.read(bookingDraftProvider);
    final start = HireScheduleRules.pickupStartAtForDate(date);

    if (draft.startAt == null) {
      notifier.setPeriod(
        startAt: start,
        endAt: BookingDraftController.defaultEndAtForStart(start),
      );
      return;
    }

    notifier.setStartDate(start);
  }

  void _onStartChanged(String value) {
    if (value.length < 10) {
      if (_startError != null) setState(() => _startError = null);
      return;
    }

    final parsed = DateSlashInputFormatter.parseStrict(value);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final maxDate = today.add(
      const Duration(days: HireScheduleRules.maxAdvanceDays),
    );

    if (parsed == null) {
      setState(() => _startError = 'Invalid date');
      return;
    }
    if (parsed.isBefore(today)) {
      setState(() => _startError = 'Past date not allowed');
      return;
    }
    if (parsed.isAfter(maxDate)) {
      setState(() => _startError = 'Too far ahead');
      return;
    }

    setState(() => _startError = null);
    _setStart(parsed);
    final updatedEnd = ref.read(bookingDraftProvider).endAt;
    if (updatedEnd != null) {
      final expectedEnd = Formatters.inputDate(updatedEnd);
      if (_endController.text != expectedEnd) {
        _endController.text = expectedEnd;
        _endError = null;
      }
    }
  }

  void _onEndChanged(String value) {
    if (value.length < 10) {
      if (_endError != null) setState(() => _endError = null);
      return;
    }

    final parsed = DateSlashInputFormatter.parseStrict(value);
    if (parsed == null) {
      setState(() => _endError = 'Invalid date');
      return;
    }

    final start = ref.read(bookingDraftProvider).startAt ?? DateTime.now();
    final earliest = DateTime(start.year, start.month, start.day);
    final latest = earliest.add(
      const Duration(days: HireScheduleRules.maxHireDays - 1),
    );

    if (parsed.isBefore(earliest)) {
      setState(() => _endError = 'Before start date');
      return;
    }
    if (parsed.isAfter(latest)) {
      setState(() => _endError = 'Max ${HireScheduleRules.maxHireDays} days');
      return;
    }

    setState(() => _endError = null);
    ref.read(bookingDraftProvider.notifier).setEndDate(parsed);
  }

  Future<void> _pickStartDate(BuildContext context, BookingDraft draft) async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final previousStart = draft.startAt;
    final initialDate =
        previousStart == null ||
            DateUtils.dateOnly(previousStart).isBefore(today)
        ? today
        : DateUtils.dateOnly(previousStart);

    final picked = await showBookingDatePicker(
      context: context,
      helpText: 'Select start date',
      initialDate: initialDate,
      firstDate: today,
      lastDate: today.add(
        const Duration(days: HireScheduleRules.maxAdvanceDays),
      ),
    );

    if (picked == null || !mounted) return;

    _setStart(picked);
    final updated = ref.read(bookingDraftProvider);
    setState(() {
      _startError = null;
      _endError = null;
      _startController.text = Formatters.inputDate(picked);
      if (updated.endAt != null) {
        _endController.text = Formatters.inputDate(updated.endAt);
      }
    });
  }

  Future<void> _pickEndDate(BuildContext context, BookingDraft draft) async {
    FocusScope.of(context).unfocus();
    var start = draft.startAt;
    if (start == null) {
      final now = DateTime.now();
      _setStart(DateTime(now.year, now.month, now.day));
      start = ref.read(bookingDraftProvider).startAt;
      if (start == null) return;
    }

    final earliest = DateTime(start.year, start.month, start.day);
    final latest = earliest.add(
      const Duration(days: HireScheduleRules.maxHireDays - 1),
    );

    final initial = draft.endAt != null && !draft.endAt!.isBefore(earliest)
        ? DateUtils.dateOnly(draft.endAt!)
        : earliest;

    final picked = await showBookingDatePicker(
      context: context,
      helpText: 'Select return date',
      initialDate: initial,
      firstDate: earliest,
      lastDate: latest,
    );

    if (picked == null || !mounted) return;

    ref.read(bookingDraftProvider.notifier).setEndDate(picked);
    setState(() {
      _endError = null;
      _endController.text = Formatters.inputDate(picked);
    });
  }

  /// Validates both date fields before proceeding to search or next step.
  bool validateBeforeSubmit() {
    _onStartChanged(_startController.text);
    _onEndChanged(_endController.text);

    final startParsed = DateSlashInputFormatter.parseStrict(
      _startController.text,
    );
    final endParsed = DateSlashInputFormatter.parseStrict(_endController.text);

    if (startParsed == null || _startError != null) {
      setState(() => _startError ??= 'Enter DD/MM/YYYY');
      AppFeedback.showInfo(
        context,
        'Enter a valid Start Date in DD/MM/YYYY format.',
      );
      return false;
    }
    if (endParsed == null || _endError != null) {
      setState(() => _endError ??= 'Enter DD/MM/YYYY');
      AppFeedback.showInfo(
        context,
        'Enter a valid Return Date in DD/MM/YYYY format.',
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookingDraftProvider);
    ref.listen<BookingDraft>(bookingDraftProvider, (_, next) {
      _syncControllersFromDraft(next);
    });

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: DateInputTile(
            label: 'Start Date',
            controller: _startController,
            focusNode: _startFocus,
            errorText: _startError,
            onChanged: _onStartChanged,
            onTapCalendar: () => _pickStartDate(context, draft),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DateInputTile(
            label: 'Return Date',
            controller: _endController,
            focusNode: _endFocus,
            errorText: _endError,
            onChanged: _onEndChanged,
            onTapCalendar: () => _pickEndDate(context, draft),
          ),
        ),
      ],
    );
  }
}

/// Shows a Material-style date picker whose manual input mode uses
/// `DD/MM/YYYY` and automatically inserts `/` separators as digits are typed.
Future<DateTime?> showBookingDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String helpText = 'Select date',
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (dialogContext) => _BookingDatePickerDialog(
      initialDate: DateUtils.dateOnly(initialDate),
      firstDate: DateUtils.dateOnly(firstDate),
      lastDate: DateUtils.dateOnly(lastDate),
      helpText: helpText,
    ),
  );
}

class _BookingDatePickerDialog extends StatefulWidget {
  const _BookingDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.helpText,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String helpText;

  @override
  State<_BookingDatePickerDialog> createState() =>
      _BookingDatePickerDialogState();
}

class _BookingDatePickerDialogState extends State<_BookingDatePickerDialog> {
  static final DateFormat _headerDateFormat = DateFormat('EEE, MMM d');

  late DateTime _selectedDate;
  late final TextEditingController _inputController;
  bool _isInputMode = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selectedDate = _clampDate(widget.initialDate);
    _inputController = TextEditingController(
      text: Formatters.inputDate(_selectedDate),
    );
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  DateTime _clampDate(DateTime date) {
    if (date.isBefore(widget.firstDate)) return widget.firstDate;
    if (date.isAfter(widget.lastDate)) return widget.lastDate;
    return date;
  }

  void _toggleMode() {
    setState(() {
      _isInputMode = !_isInputMode;
      _errorText = null;
      if (_isInputMode) {
        final text = Formatters.inputDate(_selectedDate);
        _inputController.value = TextEditingValue(
          text: text,
          selection: TextSelection(baseOffset: 0, extentOffset: text.length),
        );
      }
    });
  }

  String? _validateInput(String value, {bool requireComplete = false}) {
    final trimmed = value.trim();
    if (trimmed.length < 10) {
      return requireComplete ? 'Enter date as DD/MM/YYYY.' : null;
    }

    final parsed = DateSlashInputFormatter.parseStrict(trimmed);
    if (parsed == null) {
      return 'Invalid date.';
    }
    if (parsed.isBefore(widget.firstDate) || parsed.isAfter(widget.lastDate)) {
      return 'Date must be between ${Formatters.inputDate(widget.firstDate)} '
          'and ${Formatters.inputDate(widget.lastDate)}.';
    }
    return null;
  }

  void _onInputChanged(String value) {
    final error = _validateInput(value);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }

    final parsed = DateSlashInputFormatter.parseStrict(value);
    setState(() {
      _errorText = null;
      if (parsed != null) _selectedDate = parsed;
    });
  }

  void _submit() {
    if (_isInputMode) {
      final error = _validateInput(_inputController.text, requireComplete: true);
      if (error != null) {
        setState(() => _errorText = error);
        return;
      }
      final parsed = DateSlashInputFormatter.parseStrict(_inputController.text);
      if (parsed == null) return;
      Navigator.of(context).pop(parsed);
      return;
    }

    Navigator.of(context).pop(_selectedDate);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.helpText,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _headerDateFormat.format(_selectedDate),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _toggleMode,
                        tooltip: _isInputMode
                            ? 'Switch to calendar'
                            : 'Switch to input',
                        icon: Icon(
                          _isInputMode
                              ? Icons.calendar_today_outlined
                              : Icons.edit_outlined,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (_isInputMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: TextField(
                  controller: _inputController,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [DateSlashInputFormatter()],
                  onChanged: _onInputChanged,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Enter Date',
                    hintText: 'DD/MM/YYYY',
                    errorText: _errorText,
                  ),
                ),
              )
            else
              CalendarDatePicker(
                initialDate: _selectedDate,
                firstDate: widget.firstDate,
                lastDate: widget.lastDate,
                onDateChanged: (date) {
                  setState(() {
                    _selectedDate = date;
                    _inputController.text = Formatters.inputDate(date);
                    _errorText = null;
                  });
                },
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _submit,
                    child: const Text('OK'),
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
