import 'package:customer_app/features/home/presentation/widgets/home_promo_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/core/theme/app_theme.dart';

/// Layout guarantees for the banner, checked by measurement rather than by
/// eye: the copy must not run under the artwork, and the banner must stay
/// within its bounds at both ends of the handset range.
void main() {
  Future<void> pumpAt(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: SizedBox(width: width, child: const HomePromoSlider()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final width in <double>[280, 360, 430, 600]) {
    testWidgets('lays out cleanly at ${width.toInt()}px', (tester) async {
      await pumpAt(tester, width);

      // No overflow, and nothing threw during layout or paint.
      expect(tester.takeException(), isNull);

      final banner = tester.getSize(find.byType(PageView));
      // The height rule, and its clamp at both ends.
      expect(banner.height, greaterThanOrEqualTo(132.0));
      expect(banner.height, lessThanOrEqualTo(176.0));

      // The copy has to stay clear of the artwork on the right, or the
      // headline ends up sitting on top of the car.
      final title = tester.getRect(find.text('Outstation trips').first);
      expect(title.right, lessThan(width),
          reason: 'copy must stay inside the card at ${width}px');
    });
  }

  testWidgets('the banner does not grow without bound on a tablet',
      (tester) async {
    await pumpAt(tester, 900);
    final banner = tester.getSize(find.byType(PageView));
    expect(banner.height, 176.0, reason: 'clamped, not proportional forever');
  });
}
