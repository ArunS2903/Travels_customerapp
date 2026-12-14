import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/core/utils/formatters.dart';
import 'package:customer_app/features/booking_confirmation/providers/booking_draft_controller.dart';
import 'package:customer_app/features/home/presentation/widgets/booking_information_card.dart';
import 'package:customer_app/shared/widgets/date_input_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('booking draft rejects past start dates', () {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(bookingDraftProvider.notifier).setStartDate(yesterday);

    expect(container.read(bookingDraftProvider).startAt, isNull);
  });

  group('DateSlashInputFormatter', () {
    const formatter = DateSlashInputFormatter();

    TextEditingValue apply(String oldText, String newText) {
      return formatter.formatEditUpdate(
        TextEditingValue(
          text: oldText,
          selection: TextSelection.collapsed(offset: oldText.length),
        ),
        TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        ),
      );
    }

    test('automatically inserts / separators while typing DD/MM/YYYY', () {
      var value = apply('', '1');
      expect(value.text, '1');

      value = apply(value.text, '${value.text}5');
      expect(value.text, '15/');

      value = apply(value.text, '${value.text}1');
      expect(value.text, '15/1');

      value = apply(value.text, '${value.text}2');
      expect(value.text, '15/12/');

      value = apply(value.text, '${value.text}2026');
      expect(value.text, '15/12/2026');
    });

    test('formats pasted digits with / separators and clamps to 8 digits', () {
      final value = apply('', '25122026999');
      expect(value.text, '25/12/2026');
    });

    test('handles backspace over trailing slash cleanly', () {
      final value = apply('15/', '15');
      expect(value.text, '15');

      final second = apply('15/12/', '15/12');
      expect(second.text, '15/12');
    });

    test('parseStrict validates real calendar dates only', () {
      expect(DateSlashInputFormatter.parseStrict('25/12/2026'), DateTime(2026, 12, 25));
      expect(DateSlashInputFormatter.parseStrict('31/02/2026'), isNull);
      expect(DateSlashInputFormatter.parseStrict('32/01/2026'), isNull);
      expect(DateSlashInputFormatter.parseStrict('15/13/2026'), isNull);
      expect(DateSlashInputFormatter.parseStrict('15/12/20'), isNull);
    });
  });

  group('BookingInformationCard manual DD/MM/YYYY entry', () {
    testWidgets('displays DD/MM/YYYY and auto-formats manual input with /', (
      tester,
    ) async {
      final now = DateTime.now();
      final futureDate = DateTime(now.year + 1, 1, 15, 9);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: BookingInformationCard(onFindVehicles: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final startField = find.byType(TextField).first;
      expect(
        tester.widget<TextField>(startField).controller!.text,
        Formatters.inputDate(now),
      );

      await tester.tap(startField);
      await tester.enterText(
        startField,
        '1501${futureDate.year}',
      );
      await tester.pump();

      expect(
        tester.widget<TextField>(startField).controller!.text,
        '15/01/${futureDate.year}',
      );
      expect(
        DateUtils.dateOnly(container.read(bookingDraftProvider).startAt!),
        DateTime(futureDate.year, 1, 15),
      );
    });
  });
}
