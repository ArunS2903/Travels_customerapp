import 'package:customer_app/core/constants/booking_status.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/booking_details/models/booking.dart';
import 'package:customer_app/features/booking_details/presentation/widgets/booking_route_map.dart';
import 'package:customer_app/features/location/data/location_service.dart';
import 'package:customer_app/features/location/presentation/map_picker_screen.dart';
import 'package:customer_app/features/location/presentation/place_search_screen.dart';
import 'package:customer_app/features/location/providers/location_providers.dart';
import 'package:customer_app/shared/models/place.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class _FakeLocationService extends LocationService {
  const _FakeLocationService({
    this.resolvedAddress = 'Ramanathapuram Bus Stand, Tamil Nadu',
    this.failPosition = false,
  });

  final String? resolvedAddress;
  final bool failPosition;

  @override
  Future<Position> getCurrentPosition() async {
    if (failPosition) {
      throw const LocationException(
        LocationFailure.permissionDenied,
        'Location access denied.',
      );
    }
    return Position(
      longitude: 78.8343193,
      latitude: 9.3652354,
      timestamp: DateTime(2026),
      accuracy: 10,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  Future<String?> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    return resolvedAddress;
  }
}

void main() {
  testWidgets(
    'MapPickerScreen renders OpenStreetMap FlutterMap and resolves initial address',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            locationServiceProvider.overrideWithValue(
              const _FakeLocationService(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const MapPickerScreen(
              args: MapPickerArgs(
                target: PlaceSearchTarget.destination,
                initialLatitude: 9.3652354,
                initialLongitude: 78.8343193,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('Set destination'), findsOneWidget);
      expect(find.text('Ramanathapuram Bus Stand, Tamil Nadu'), findsOneWidget);
      expect(find.text('Confirm destination'), findsOneWidget);
    },
  );

  testWidgets(
    'MapPickerScreen falls back to default center when GPS is unavailable',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            locationServiceProvider.overrideWithValue(
              const _FakeLocationService(
                resolvedAddress: 'Ramanathapuram, Tamil Nadu',
                failPosition: true,
              ),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const MapPickerScreen(
              args: MapPickerArgs(target: PlaceSearchTarget.destination),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.text('Ramanathapuram, Tamil Nadu'), findsOneWidget);
    },
  );

  testWidgets(
    'BookingRouteMap renders FlutterMap with route polyline and markers',
    (tester) async {
      final booking = Booking(
        id: 'b1',
        bookingCode: 'TX-0001',
        customerName: 'Test Customer',
        vehicleTypeName: 'Sedan',
        pickup: const Place(
          address: 'Ramanathapuram',
          latitude: 9.3652,
          longitude: 78.8343,
        ),
        destination: const Place(
          address: 'Rameswaram',
          latitude: 9.2876,
          longitude: 79.3129,
        ),
        distanceKm: 56,
        durationMinutes: 75,
        estimatedFare: 1400,
        status: BookingStatus.confirmed,
        paymentMethod: PaymentMethod.cash,
        paymentStatus: PaymentStatus.pending,
        createdAt: DateTime(2026),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: BookingRouteMap(booking: booking)),
        ),
      );

      await tester.pump();

      expect(find.byType(FlutterMap), findsOneWidget);
      expect(find.byType(PolylineLayer), findsOneWidget);
      expect(find.byType(MarkerLayer), findsOneWidget);
      expect(find.text('Direct line, not the driving route'), findsOneWidget);
    },
  );
}
