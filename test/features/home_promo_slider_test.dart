import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/home/presentation/widgets/home_promo_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The banner carousel: it has to advance on its own, show where it is, and
/// stop cleanly. A periodic timer that outlives the widget is the failure this
/// file exists to catch - the test framework fails on a pending timer, so
/// `dispose` forgetting to cancel cannot pass silently.
void main() {
  Widget host({double width = 360}) => MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: const HomePromoSlider()),
          ),
        ),
      );

  /// Long enough for the timer to fire and the page animation to finish.
  Future<void> advance(WidgetTester tester) async {
    await tester.pump(HomePromoSlider.interval);
    await tester.pump(HomePromoSlider.transition);
    await tester.pumpAndSettle();
  }

  testWidgets('starts on the first slide with three indicators', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Outstation trips'), findsOneWidget);
    // One dot per slide, no more: a stale indicator is a real bug people see.
    expect(find.byType(AnimatedContainer), findsNWidgets(3));
  });

  testWidgets('advances on its own, and wraps back to the first slide',
      (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    await advance(tester);
    expect(find.text('Airport transfers'), findsOneWidget);

    await advance(tester);
    expect(find.text('Drivers you can place'), findsOneWidget);

    // The loop is the point: the third slide is followed by the first again,
    // without sweeping backwards through the strip.
    await advance(tester);
    expect(find.text('Outstation trips'), findsOneWidget);
  });

  testWidgets('the active dot follows the slide', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    List<double> dotWidths() => tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((dot) => (dot.constraints?.maxWidth ?? 0))
        .toList();

    // The active dot is the wide one.
    var widths = dotWidths();
    expect(widths.first, greaterThan(widths[1]));

    await advance(tester);
    widths = dotWidths();
    expect(widths[1], greaterThan(widths.first));
  });

  testWidgets('renders without overflow on a narrow handset', (tester) async {
    await tester.pumpWidget(host(width: 280));
    await tester.pumpAndSettle();

    expect(find.text('Outstation trips'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancels its timer when it leaves the tree', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    // Replacing the tree disposes the slider. If the periodic timer survived,
    // the framework fails this test with a pending-timer error.
    await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
    await tester.pump(HomePromoSlider.interval * 3);

    expect(find.byType(HomePromoSlider), findsNothing);
  });
}
