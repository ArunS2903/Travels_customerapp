import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/providers/app_providers.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/authentication/models/customer.dart';
import 'package:customer_app/features/authentication/providers/auth_controller.dart';
import 'package:customer_app/features/booking_confirmation/providers/booking_draft_controller.dart';
import 'package:customer_app/features/booking_details/data/booking_repository.dart';
import 'package:customer_app/features/booking_details/models/booking.dart';
import 'package:customer_app/features/booking_history/providers/booking_history_providers.dart';
import 'package:customer_app/features/location/data/location_service.dart';
import 'package:customer_app/features/location/data/places_service.dart';
import 'package:customer_app/features/location/data/service_area.dart';
import 'package:customer_app/features/location/presentation/map_picker_screen.dart';
import 'package:customer_app/features/location/presentation/place_search_screen.dart';
import 'package:customer_app/features/location/providers/location_providers.dart';
import 'package:customer_app/shared/models/paginated_result.dart';
import 'package:customer_app/shared/models/place.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

class _FakeLocationService extends LocationService {
  const _FakeLocationService({
    this.searchResults = const [],
    this.positionLat = 9.3652354,
    this.positionLng = 78.8343193,
    this.resolvedAddress = 'Ramanathapuram, Tamil Nadu',
  });

  final List<Place> searchResults;
  final double positionLat;
  final double positionLng;
  final String? resolvedAddress;

  @override
  Future<List<Place>> searchByAddress(
    String query, {
    bool restrictToRamanathapuram = false,
  }) async {
    return searchResults;
  }

  @override
  Future<Position> getCurrentPosition() async => Position(
        longitude: positionLng,
        latitude: positionLat,
        timestamp: DateTime(2026),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );

  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async =>
      resolvedAddress;
}

class _StubPlacesService extends PlacesService {
  _StubPlacesService({
    this.suggestions = const [],
    this.resolvedPlace,
  });

  final List<PlaceSuggestion> suggestions;
  final Place? resolvedPlace;

  @override
  Future<List<PlaceSuggestion>> autocomplete(
    String query, {
    double? latitude,
    double? longitude,
    bool restrictToRamanathapuram = false,
    CancelToken? cancelToken,
  }) async =>
      suggestions;

  @override
  Future<Place?> resolve(PlaceSuggestion suggestion) async =>
      suggestion.resolved ?? resolvedPlace;
}

class _StaticAuthController extends StateNotifier<AuthState>
    implements AuthController {
  _StaticAuthController(Customer customer)
      : super(AuthState(status: AuthStatus.authenticated, customer: customer));

  @override
  Future<void> refreshProfile() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubBookingRepository extends BookingRepository {
  _StubBookingRepository() : super(ApiClient(Dio()));

  @override
  Future<PaginatedResult<BookingSummary>> fetchBookings({
    BookingTab? tab,
    int page = 1,
    int limit = 10,
    CancelToken? cancelToken,
  }) async =>
      const PaginatedResult(
        items: [],
        page: 1,
        limit: 10,
        total: 0,
        hasMore: false,
      );
}

void main() {
  const ramnadTown = Place(
    address: 'Ramanathapuram Bus Stand, Ramanathapuram, Tamil Nadu',
    latitude: 9.3652354,
    longitude: 78.8343193,
  );
  const paramakudi = Place(
    address: 'Paramakudi, Ramanathapuram, Tamil Nadu',
    latitude: 9.5450,
    longitude: 78.5900,
  );
  const rameswaram = Place(
    address: 'Rameswaram Temple, Rameswaram, Tamil Nadu',
    latitude: 9.2876,
    longitude: 79.3129,
  );
  const madurai = Place(
    address: 'Periyar Bus Stand, Madurai, Tamil Nadu',
    latitude: 9.9252,
    longitude: 78.1198,
  );
  const coimbatore = Place(
    address: 'Gandhipuram, Coimbatore, Tamil Nadu',
    latitude: 11.0183,
    longitude: 76.9725,
  );

  group('ServiceArea.isWithinRamanathapuramDistrict', () {
    test('accepts locations inside Ramanathapuram District', () {
      expect(ServiceArea.isWithinRamanathapuramDistrict(ramnadTown), isTrue);
      expect(ServiceArea.isWithinRamanathapuramDistrict(paramakudi), isTrue);
      expect(ServiceArea.isWithinRamanathapuramDistrict(rameswaram), isTrue);
    });

    test('rejects locations outside Ramanathapuram District and invalid places', () {
      expect(ServiceArea.isWithinRamanathapuramDistrict(madurai), isFalse);
      expect(ServiceArea.isWithinRamanathapuramDistrict(coimbatore), isFalse);
      expect(
        ServiceArea.isWithinRamanathapuramDistrict(
          const Place(address: 'Origin', latitude: 0, longitude: 0),
        ),
        isFalse,
      );
      expect(ServiceArea.isWithinRamanathapuramDistrict(null), isFalse);
    });
  });

  group('PlacesService district restriction', () {
    test('filters out-of-district suggestions when restrictToRamanathapuram is true', () async {
      final service = PlacesService(
        locationService: const _FakeLocationService(
          searchResults: [paramakudi, madurai, coimbatore],
        ),
      );

      final pickupResults = await service.autocomplete(
        'Bus Stand',
        restrictToRamanathapuram: true,
      );
      expect(pickupResults.length, 1);
      expect(pickupResults.single.title, 'Paramakudi');

      final destinationResults = await service.autocomplete(
        'Bus Stand',
        restrictToRamanathapuram: false,
      );
      expect(destinationResults.length, 3);
    });
  });

  group('PlaceSearchScreen pickup restrictions', () {
    const customer = Customer(
      id: 'c1',
      fullName: 'Asha',
      savedAddresses: [
        SavedAddress(
          id: 's1',
          label: 'Home Ramnad',
          address: 'Kenikarai, Ramanathapuram, Tamil Nadu',
          latitude: 9.3652,
          longitude: 78.8343,
        ),
        SavedAddress(
          id: 's2',
          label: 'Office Madurai',
          address: 'Anna Nagar, Madurai, Tamil Nadu',
          latitude: 9.9252,
          longitude: 78.1198,
        ),
      ],
    );

    testWidgets(
      'filters saved and recent shortcuts to Ramanathapuram District for pickup only',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                (_) => _StaticAuthController(customer),
              ),
              bookingRepositoryProvider.overrideWithValue(
                _StubBookingRepository(),
              ),
              recentBookedDestinationsProvider.overrideWith(
                (ref) async => [rameswaram, coimbatore],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const PlaceSearchScreen(
                args: PlaceSearchArgs(target: PlaceSearchTarget.pickup),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Pickup is available only within Ramanathapuram District.'),
          findsOneWidget,
        );
        expect(find.text('Home Ramnad'), findsOneWidget);
        expect(find.text('Office Madurai'), findsNothing);
        expect(find.text('Rameswaram Temple'), findsOneWidget);
        expect(find.text('Gandhipuram'), findsNothing);
      },
    );

    testWidgets(
      'keeps out-of-district shortcuts visible for destination search',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authControllerProvider.overrideWith(
                (_) => _StaticAuthController(customer),
              ),
              bookingRepositoryProvider.overrideWithValue(
                _StubBookingRepository(),
              ),
              recentBookedDestinationsProvider.overrideWith(
                (ref) async => [rameswaram, coimbatore],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const PlaceSearchScreen(
                args: PlaceSearchArgs(target: PlaceSearchTarget.destination),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home Ramnad'), findsOneWidget);
        expect(find.text('Office Madurai'), findsOneWidget);
        expect(find.text('Rameswaram Temple'), findsOneWidget);
        expect(find.text('Gandhipuram'), findsOneWidget);
      },
    );

    testWidgets(
      'blocks selecting an out-of-district resolved suggestion for pickup',
      (tester) async {
        final stubPlaces = _StubPlacesService(
          suggestions: const [
            PlaceSuggestion(
              title: 'Anna Nagar',
              subtitle: 'Madurai, Tamil Nadu',
              placeId: 'p_madurai',
            ),
          ],
          resolvedPlace: madurai,
        );

        final router = GoRouter(
          initialLocation: '/search',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, __) => const Scaffold(body: Text('Home')),
            ),
            GoRoute(
              path: '/search',
              builder: (_, __) => const PlaceSearchScreen(
                args: PlaceSearchArgs(target: PlaceSearchTarget.pickup),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              placesServiceProvider.overrideWithValue(stubPlaces),
              authControllerProvider.overrideWith(
                (_) => _StaticAuthController(customer),
              ),
              bookingRepositoryProvider.overrideWithValue(
                _StubBookingRepository(),
              ),
              recentBookedDestinationsProvider.overrideWith((ref) async => []),
            ],
            child: MaterialApp.router(
              theme: AppTheme.light,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Anna Nagar');
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();

        expect(find.text('Anna Nagar'), findsOneWidget);
        await tester.tap(find.text('Anna Nagar'));
        await tester.pumpAndSettle();

        expect(find.text(ServiceArea.outsideDistrictMessage), findsOneWidget);
        expect(find.byType(PlaceSearchScreen), findsOneWidget);
      },
    );
  });

  group('MapPickerScreen pickup restrictions', () {
    testWidgets(
      'starts inside Ramanathapuram when initial coordinates are outside district',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              locationServiceProvider.overrideWithValue(
                const _FakeLocationService(
                  positionLat: 9.9252,
                  positionLng: 78.1198,
                  resolvedAddress: 'Ramanathapuram Center',
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MapPickerScreen(
                args: MapPickerArgs(
                  target: PlaceSearchTarget.pickup,
                  initialLatitude: 9.9252,
                  initialLongitude: 78.1198,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ramanathapuram Center'), findsOneWidget);
        final button = tester.widget<ElevatedButton>(
          find.byType(ElevatedButton),
        );
        expect(button.onPressed, isNotNull);
      },
    );

    testWidgets(
      'disables Confirm pickup and warns when locating outside Ramanathapuram District',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              locationServiceProvider.overrideWithValue(
                const _FakeLocationService(
                  positionLat: 9.9252,
                  positionLng: 78.1198,
                  resolvedAddress: 'Madurai, Tamil Nadu',
                ),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const MapPickerScreen(
                args: MapPickerArgs(
                  target: PlaceSearchTarget.pickup,
                  initialLatitude: 9.3652354,
                  initialLongitude: 78.8343193,
                  initialAddress: 'Ramanathapuram Bus Stand',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Use my location'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('outside Ramanathapuram District'),
          findsOneWidget,
        );
        final button = tester.widget<ElevatedButton>(
          find.byType(ElevatedButton),
        );
        expect(button.onPressed, isNull);
      },
    );
  });

  group('BookingDraftController.swapPickupAndDestination', () {
    test('refuses swap when destination is outside Ramanathapuram District', () {
      final controller = BookingDraftController()
        ..setPickup(ramnadTown)
        ..setDestination(madurai);

      final swapped = controller.swapPickupAndDestination();

      expect(swapped, isFalse);
      expect(controller.state.pickup, ramnadTown);
      expect(controller.state.destination, madurai);
    });

    test('allows swap when both pickup and destination are inside Ramanathapuram District', () {
      final controller = BookingDraftController()
        ..setPickup(ramnadTown)
        ..setDestination(rameswaram);

      final swapped = controller.swapPickupAndDestination();

      expect(swapped, isTrue);
      expect(controller.state.pickup, rameswaram);
      expect(controller.state.destination, ramnadTown);
    });
  });
}
