import 'package:customer_app/core/providers/app_providers.dart';
import 'package:customer_app/core/storage/prefs_store.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/core/theme/theme_controller.dart';
import 'package:customer_app/features/home/presentation/widgets/booking_information_card.dart';
import 'package:customer_app/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:customer_app/features/home/presentation/widgets/quick_actions_row.dart';
import 'package:customer_app/features/home/presentation/widgets/safety_banner.dart';
import 'package:customer_app/shared/widgets/theme_mode_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ThemeModeController & ThemeModeSelector', () {
    testWidgets('persists selected light and dark theme modes', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PrefsStore.create();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [prefsStoreProvider.overrideWithValue(prefs)],
          child: Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(themeModeProvider);
              return MaterialApp(
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: mode,
                home: const Scaffold(body: ThemeModeSelector()),
              );
            },
          ),
        ),
      );

      expect(prefs.themeMode, 'system');

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(prefs.themeMode, 'dark');

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();
      expect(prefs.themeMode, 'light');
    });
  });

  group('Redesigned Home widgets render in both Dark and Light themes', () {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets('renders home sections cleanly in ${brightness.name}', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await PrefsStore.create();
        var findTapped = false;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [prefsStoreProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.dark
                  : AppTheme.light,
              home: Scaffold(
                bottomNavigationBar: HomeBottomNav(
                  onTapHome: () {},
                  onTapBookings: () {},
                  onTapSupport: () {},
                  onTapMore: () {},
                ),
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      BookingInformationCard(
                        onFindVehicles: () => findTapped = true,
                      ),
                      QuickActionsRow(
                        onSavedPlaces: () {},
                        onBookings: () {},
                        onSupport: () {},
                        onOffers: () {},
                        onViewAll: () {},
                      ),
                      const SafetyBanner(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Booking Information'), findsOneWidget);
        expect(find.text('Quick Booking'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Tomorrow'), findsOneWidget);
        expect(find.text('This Weekend'), findsOneWidget);
        expect(find.text('Find Available Vehicles'), findsOneWidget);
        expect(find.text('Quick Actions'), findsOneWidget);
        expect(find.text('Your safety is our priority'), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Bookings'), findsOneWidget);
        expect(find.text('Support'), findsNWidgets(2));
        expect(find.text('More'), findsOneWidget);

        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();
        expect(find.text('1 day'), findsOneWidget);

        await tester.tap(find.text('Find Available Vehicles'));
        await tester.pump();
        expect(findTapped, isTrue);
      });
    }
  });
}
