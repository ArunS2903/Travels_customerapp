import 'package:customer_app/core/providers/app_providers.dart';
import 'package:customer_app/core/storage/prefs_store.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/core/theme/theme_controller.dart';
import 'package:customer_app/features/fleet/models/fleet_vehicle.dart';
import 'package:customer_app/features/fleet/presentation/widgets/vehicle_card.dart';
import 'package:customer_app/features/home/presentation/widgets/booking_information_card.dart';
import 'package:customer_app/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:customer_app/features/home/presentation/widgets/promo_banner_carousel.dart';
import 'package:customer_app/features/home/presentation/widgets/quick_actions_row.dart';
import 'package:customer_app/features/home/presentation/widgets/recent_destinations_section.dart';
import 'package:customer_app/features/home/presentation/widgets/safety_banner.dart';
import 'package:customer_app/features/home/presentation/widgets/vehicle_category_strip.dart';
import 'package:customer_app/features/vehicle_selection/models/vehicle_estimate.dart';
import 'package:customer_app/features/vehicle_selection/providers/vehicle_providers.dart';
import 'package:customer_app/shared/models/place.dart';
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

  group('Redesigned Home & Fleet widgets render in both Dark and Light themes', () {
    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets('renders home sections cleanly in ${brightness.name}', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await PrefsStore.create();
        var searchTapped = false;
        var helpTapped = false;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              prefsStoreProvider.overrideWithValue(prefs),
              vehicleTypesProvider.overrideWith(
                (ref) async => const [
                  VehicleType(
                    id: 'v1',
                    name: 'Sedan',
                    code: 'SEDAN',
                    passengerCapacity: 4,
                  ),
                  VehicleType(
                    id: 'v2',
                    name: 'SUV',
                    code: 'SUV',
                    passengerCapacity: 6,
                  ),
                ],
              ),
            ],
            child: MaterialApp(
              theme: brightness == Brightness.dark
                  ? AppTheme.dark
                  : AppTheme.light,
              home: Scaffold(
                bottomNavigationBar: HomeBottomNav(
                  onTapHome: () {},
                  onTapBookings: () {},
                  onTapSupport: () {},
                  onTapHelp: () => helpTapped = true,
                ),
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      PromoBannerCarousel(onExplore: () {}),
                      BookingInformationCard(
                        pickup: const Place(
                          address: 'Coimbatore, Tamil Nadu',
                          latitude: 11.0168,
                          longitude: 76.9558,
                        ),
                        destination: const Place(
                          address: 'Pollachi, Tamil Nadu',
                          latitude: 10.658,
                          longitude: 77.008,
                        ),
                        onFindVehicles: () => searchTapped = true,
                      ),
                      QuickActionsRow(
                        onSavedPlaces: () {},
                        onBookings: () {},
                        onSupport: () {},
                        onOffers: () {},
                        onViewAll: () {},
                      ),
                      const VehicleCategoryStrip(),
                      RecentDestinationsSection(
                        recents: const [
                          Place(
                            address:
                                'Palaghat, Pollachi, Tamil Nadu - 642001',
                            latitude: 10.658,
                            longitude: 77.008,
                          ),
                        ],
                        onSelect: (_) {},
                        onSearchDestination: () {},
                        onClearAll: () {},
                      ),
                      const SafetyBanner(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Travel Smart'), findsOneWidget);
        expect(find.text('with PP Travels'), findsOneWidget);
        expect(find.text('Ride Now'), findsOneWidget);
        expect(find.text('Airport'), findsOneWidget);
        expect(find.text('Hourly'), findsOneWidget);
        expect(find.text('Outstation'), findsOneWidget);
        expect(find.text('From (Pickup Location)'), findsOneWidget);
        expect(find.text('To (Drop Location)'), findsOneWidget);
        expect(find.text('Coimbatore'), findsOneWidget);
        expect(find.text('Pollachi'), findsOneWidget);
        expect(find.text('Start Date'), findsOneWidget);
        expect(find.text('Return Date'), findsOneWidget);
        expect(find.text('Pick Up Time'), findsOneWidget);
        // Only the VehicleCategoryStrip has "Available Vehicles" now;
        // the pill next to Pick Up Time was removed.
        expect(find.text('Available Vehicles'), findsOneWidget);
        expect(find.text('Search Vehicles'), findsOneWidget);
        expect(find.text('Quick Actions'), findsOneWidget);
        expect(find.text('Sedan'), findsOneWidget);
        expect(find.text('4 Seater'), findsOneWidget);
        expect(find.text('Recent Destinations'), findsOneWidget);
        expect(find.text('Clear All'), findsOneWidget);
        expect(find.text('Your Safety is Our Priority'), findsOneWidget);

        final bottomNav = find.byType(HomeBottomNav);
        expect(
          find.descendant(of: bottomNav, matching: find.text('Home')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Bookings')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Support')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('Help')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: bottomNav, matching: find.text('More')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: bottomNav,
            matching: find.byIcon(Icons.more_horiz_rounded),
          ),
          findsNothing,
        );

        await tester.tap(find.text('Help'));
        await tester.pump();
        expect(helpTapped, isTrue);

        await tester.tap(find.text('Search Vehicles'));
        await tester.pump();
        expect(searchTapped, isTrue);
      });
    }

    testWidgets('VehicleCard renders Available and Already Booked states', (
      tester,
    ) async {
      const sampleVehicle = FleetVehicle(
        id: 'veh1',
        name: 'Swift Dzire',
        brand: 'Maruti',
        model: 'Dzire',
        year: 2024,
        category: 'car',
        seatingCapacity: 4,
        fuelType: 'petrol',
        transmission: 'manual',
        pricePerDay: 2200,
        currencySymbol: '₹',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  VehicleCard(
                    vehicle: sampleVehicle,
                    days: 1,
                    availabilityState: VehicleAvailabilityState.available,
                    onTap: () {},
                  ),
                  VehicleCard(
                    vehicle: sampleVehicle,
                    days: 1,
                    availabilityState: VehicleAvailabilityState.alreadyBooked,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Already Booked'), findsOneWidget);
    });
  });
}
