import 'package:customer_app/core/constants/booking_status.dart';
import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/providers/app_providers.dart';
import 'package:customer_app/core/routing/app_routes.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/authentication/models/customer.dart';
import 'package:customer_app/features/authentication/providers/auth_controller.dart';
import 'package:customer_app/features/booking_confirmation/presentation/vehicle_booking_screen.dart';
import 'package:customer_app/features/booking_details/data/booking_repository.dart';
import 'package:customer_app/features/booking_details/models/booking.dart';
import 'package:customer_app/features/booking_details/presentation/booking_details_screen.dart';
import 'package:customer_app/features/booking_details/presentation/booking_vehicle_screen.dart';
import 'package:customer_app/features/booking_history/presentation/my_bookings_screen.dart';
import 'package:customer_app/features/fleet/data/fleet_repository.dart';
import 'package:customer_app/features/fleet/models/fleet_vehicle.dart';
import 'package:customer_app/features/fleet/presentation/vehicle_details_screen.dart';
import 'package:customer_app/features/home/presentation/home_screen.dart';
import 'package:customer_app/features/home/presentation/widgets/available_vehicles_section.dart';
import 'package:customer_app/features/home/presentation/widgets/recent_destinations_section.dart';
import 'package:customer_app/features/home/presentation/widgets/vehicle_category_strip.dart';
import 'package:customer_app/features/location/providers/location_providers.dart';
import 'package:customer_app/features/notifications/providers/notification_providers.dart';
import 'package:customer_app/features/realtime/socket_service.dart';
import 'package:customer_app/features/support/models/business_contact.dart';
import 'package:customer_app/shared/models/paginated_result.dart';
import 'package:customer_app/shared/models/place.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _StubFleetRepository extends FleetRepository {
  _StubFleetRepository(this.vehicles) : super(ApiClient(Dio()));

  final List<FleetVehicle> vehicles;

  @override
  Future<PaginatedResult<FleetVehicle>> fetchVehicles({
    String? category,
    bool availableOnly = true,
    int page = 1,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    final items = availableOnly
        ? vehicles.where((v) => v.isAvailable).toList()
        : vehicles;
    return PaginatedResult(
      items: items,
      page: 1,
      limit: limit,
      total: items.length,
      hasMore: false,
    );
  }

  @override
  Future<FleetVehicle> fetchVehicle(
    String vehicleId, {
    CancelToken? cancelToken,
  }) async =>
      vehicles.firstWhere((v) => v.id == vehicleId);

  @override
  Future<VehicleAvailability> fetchAvailability(
    String vehicleId, {
    DateTime? from,
    DateTime? to,
    CancelToken? cancelToken,
  }) async =>
      VehicleAvailability(vehicleId: vehicleId, takenDays: const []);

  @override
  Future<HireQuote> quoteHire({
    required String vehicleId,
    required HirePeriod period,
    CancelToken? cancelToken,
  }) async {
    final vehicle = vehicles.firstWhere((v) => v.id == vehicleId);
    return HireQuote(
      vehicle: vehicle,
      startAt: period.startAt,
      endAt: period.endAt,
      days: period.days,
      dailyRate: vehicle.pricePerDay ?? 2500,
      hireCharge: (vehicle.pricePerDay ?? 2500) * period.days,
      securityDeposit: 1000,
      amountDue: (vehicle.pricePerDay ?? 2500) * period.days + 1000,
      currency: 'INR',
      currencySymbol: '₹',
      isAvailable: true,
      paymentMethods: const ['GPay', 'Cash'],
    );
  }
}

class _StubBookingRepository extends BookingRepository {
  _StubBookingRepository({
    this.upcoming = const [],
    this.completed = const [],
    this.cancelled = const [],
    Map<String, BookingDetail>? detailsById,
  }) : detailsById = detailsById ?? const {},
       super(ApiClient(Dio()));

  final List<BookingSummary> upcoming;
  final List<BookingSummary> completed;
  final List<BookingSummary> cancelled;
  final Map<String, BookingDetail> detailsById;

  @override
  Future<PaginatedResult<BookingSummary>> fetchBookings({
    BookingTab? tab,
    int page = 1,
    int limit = 10,
    CancelToken? cancelToken,
  }) async {
    final list = switch (tab) {
      BookingTab.upcoming => upcoming,
      BookingTab.completed => completed,
      BookingTab.cancelled => cancelled,
      null => [...upcoming, ...completed, ...cancelled],
    };
    return PaginatedResult(
      items: list,
      page: 1,
      limit: limit,
      total: list.length,
      hasMore: false,
    );
  }

  @override
  Future<BookingDetail> fetchBooking(
    String bookingId, {
    CancelToken? cancelToken,
  }) async =>
      detailsById[bookingId]!;
}

class _StaticAuthController extends StateNotifier<AuthState>
    implements AuthController {
  _StaticAuthController()
    : super(
        AuthState(
          status: AuthStatus.authenticated,
          customer: const Customer(
            id: 'c1',
            fullName: 'Asha Babu',
            phone: '+919876543210',
            email: 'asha@example.com',
          ),
        ),
      );

  @override
  Future<void> refreshProfile() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

FleetVehicle _fleetVehicle({
  required String id,
  required String name,
  bool isAvailable = true,
  String? availabilityStatus,
}) => FleetVehicle(
  id: id,
  name: name,
  brand: 'Toyota',
  model: 'Innova',
  year: 2024,
  category: 'suv',
  seatingCapacity: 7,
  fuelType: 'diesel',
  transmission: 'manual',
  pricePerDay: 3500,
  currencySymbol: '₹',
  isAvailable: isAvailable,
  availabilityStatus: availabilityStatus ?? (isAvailable ? 'available' : 'booked'),
);

BookingSummary _summary({
  required String id,
  required String code,
  required BookingStatus status,
  required String plate,
}) => BookingSummary(
  id: id,
  bookingCode: code,
  pickupAddress: 'Coimbatore',
  destinationAddress: 'Ooty',
  vehicleTypeName: 'SUV',
  vehicleName: 'Innova Crysta',
  registrationNumber: plate,
  status: status,
  paymentStatus: PaymentStatus.pending,
  createdAt: DateTime(2026, 12, 11, 9),
  displayFare: 3500,
  currencySymbol: '₹',
  hireStartAt: DateTime(2026, 12, 12, 9),
  hireEndAt: DateTime(2026, 12, 13, 9),
  hireDays: 1,
);

Booking _booking({
  required String id,
  required String code,
  required BookingStatus status,
  required String plate,
}) => Booking(
  id: id,
  bookingCode: code,
  customerName: 'Asha Babu',
  customerPhone: '+919876543210',
  vehicleTypeName: 'SUV',
  vehicle: BookingVehicle(
    id: 'v1',
    name: 'Innova Crysta',
    brand: 'Toyota',
    model: 'Innova',
    year: 2024,
    registrationNumber: plate,
  ),
  pickup: const Place(
    address: 'Coimbatore',
    latitude: 11.0168,
    longitude: 76.9558,
  ),
  destination: const Place(
    address: 'Ooty',
    latitude: 11.4102,
    longitude: 76.6950,
  ),
  distanceKm: 86,
  durationMinutes: 150,
  estimatedFare: 3500,
  status: status,
  paymentMethod: PaymentMethod.cash,
  paymentStatus: PaymentStatus.pending,
  createdAt: DateTime(2026, 12, 11, 9),
  driver: BookingDriver(
    name: 'Rahul Kumar',
    phone: '+919812345678',
    vehicleNumber: plate,
  ),
  driverAllocation: const BookingDriverAllocation(
    status: DriverAllocationStatus.allocated,
    driverName: 'Rahul Kumar',
    driverPhone: '+919812345678',
  ),
);

List<Override> _baseOverrides({
  required FleetRepository fleetRepo,
  BookingRepository? bookingRepo,
}) => [
  fleetRepositoryProvider.overrideWithValue(fleetRepo),
  if (bookingRepo != null) bookingRepositoryProvider.overrideWithValue(bookingRepo),
  authControllerProvider.overrideWith((_) => _StaticAuthController()),
  currentPlaceProvider.overrideWith(
    (ref) async => const Place(
      address: 'Gandhipuram, Coimbatore',
      latitude: 11.0183,
      longitude: 76.9725,
    ),
  ),
  unreadNotificationCountProvider.overrideWith((ref) async => 0),
  businessContactProvider.overrideWith(
    (ref) async => const BusinessContact(businessName: 'PP Travels'),
  ),
  bookingUpdateStreamProvider.overrideWith((ref) => const Stream.empty()),
];

void main() {
  testWidgets(
    'HomeScreen shows one Available Vehicles section (available only) and removes Recent Destinations',
    (tester) async {
      final fleetRepo = _StubFleetRepository([
        _fleetVehicle(id: 'v1', name: 'Innova Crysta', isAvailable: true),
        _fleetVehicle(id: 'v2', name: 'Booked Dzire', isAvailable: false),
        _fleetVehicle(
          id: 'v3',
          name: 'Workshop Ertiga',
          isAvailable: false,
          availabilityStatus: 'under_maintenance',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(fleetRepo: fleetRepo),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Exactly one Available Vehicles section, no duplicate category strip,
      // and no Recent Destinations section.
      expect(find.byType(AvailableVehiclesSection), findsOneWidget);
      expect(find.byType(VehicleCategoryStrip), findsNothing);
      expect(find.byType(RecentDestinationsSection), findsNothing);
      expect(find.text('Available Vehicles'), findsOneWidget);
      expect(find.text('Recent Destinations'), findsNothing);

      // Only available vehicles are shown.
      expect(find.text('Innova Crysta'), findsOneWidget);
      expect(find.text('Booked Dzire'), findsNothing);
      expect(find.text('Workshop Ertiga'), findsNothing);
    },
  );

  testWidgets(
    'Clicking a vehicle opens details with Book This Vehicle, then navigates to booking flow with Next',
    (tester) async {
      final fleetRepo = _StubFleetRepository([
        _fleetVehicle(id: 'v1', name: 'Innova Crysta', isAvailable: true),
      ]);

      final router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, __) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.vehicleDetails,
            builder: (_, state) => VehicleDetailsScreen(
              vehicleId: state.pathParameters['vehicleId']!,
            ),
          ),
          GoRoute(
            path: AppRoutes.vehicleBooking,
            builder: (_, state) => VehicleBookingScreen(
              vehicleId: state.pathParameters['vehicleId']!,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(fleetRepo: fleetRepo),
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll down to Available Vehicles and open vehicle details.
      await tester.scrollUntilVisible(
        find.text('Innova Crysta'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Innova Crysta'));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Book This Vehicle'), findsOneWidget);
      // Vehicle number must not be visible before booking is confirmed.
      expect(find.textContaining('TN01'), findsNothing);

      await tester.tap(find.text('Book This Vehicle'));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleBookingScreen), findsOneWidget);
      expect(find.text('Pickup Location'), findsOneWidget);
      expect(find.text('Drop-off Location'), findsOneWidget);
      expect(find.text('Start Date'), findsOneWidget);
      expect(find.text('Return Date'), findsOneWidget);
      expect(find.text('Pickup Time'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Other Required Details'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Other Required Details'), findsOneWidget);
    },
  );

  testWidgets(
    'MyBookingsScreen shows only View Details button and hides Vehicle Number on Completed and Cancelled',
    (tester) async {
      final bookingRepo = _StubBookingRepository(
        upcoming: [
          _summary(
            id: 'b1',
            code: 'TX-0001',
            status: BookingStatus.confirmed,
            plate: 'TN01AB1234',
          ),
        ],
        completed: [
          _summary(
            id: 'b2',
            code: 'TX-0002',
            status: BookingStatus.completed,
            plate: 'TN02CD5678',
          ),
        ],
        cancelled: [
          _summary(
            id: 'b3',
            code: 'TX-0003',
            status: BookingStatus.cancelled,
            plate: 'TN03EF9012',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(
            fleetRepo: _StubFleetRepository(const []),
            bookingRepo: bookingRepo,
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const MyBookingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Upcoming tab: only View Details button, and Vehicle Number IS shown.
      expect(find.text('View Details'), findsOneWidget);
      expect(find.text('Track Booking'), findsNothing);
      expect(find.text('Book Again'), findsNothing);
      expect(find.text('TN01AB1234'), findsOneWidget);

      // Completed tab: only View Details button, and Vehicle Number is HIDDEN.
      await tester.tap(find.text('Completed'));
      await tester.pumpAndSettle();
      expect(find.text('View Details'), findsOneWidget);
      expect(find.text('Book Again'), findsNothing);
      expect(find.text('TN02CD5678'), findsNothing);

      // Cancelled tab: only View Details button, and Vehicle Number is HIDDEN.
      await tester.tap(find.text('Cancelled'));
      await tester.pumpAndSettle();
      expect(find.text('View Details'), findsOneWidget);
      expect(find.text('Book Again'), findsNothing);
      expect(find.text('TN03EF9012'), findsNothing);
    },
  );

  testWidgets(
    'BookingDetailsScreen and BookingVehicleScreen show Vehicle Number only for Upcoming bookings',
    (tester) async {
      final upcomingDetail = BookingDetail(
        booking: _booking(
          id: 'b1',
          code: 'TX-0001',
          status: BookingStatus.confirmed,
          plate: 'TN01AB1234',
        ),
        cancellation: const CancellationInfo(
          canCancel: true,
          estimatedFee: 0,
          feeWaived: true,
          reasons: [],
        ),
      );
      final completedDetail = BookingDetail(
        booking: _booking(
          id: 'b2',
          code: 'TX-0002',
          status: BookingStatus.completed,
          plate: 'TN02CD5678',
        ),
        cancellation: const CancellationInfo(
          canCancel: false,
          estimatedFee: 0,
          feeWaived: true,
          reasons: [],
        ),
      );
      final cancelledDetail = BookingDetail(
        booking: _booking(
          id: 'b3',
          code: 'TX-0003',
          status: BookingStatus.cancelled,
          plate: 'TN03EF9012',
        ),
        cancellation: const CancellationInfo(
          canCancel: false,
          estimatedFee: 0,
          feeWaived: true,
          reasons: [],
        ),
      );

      final bookingRepo = _StubBookingRepository(
        detailsById: {
          'b1': upcomingDetail,
          'b2': completedDetail,
          'b3': cancelledDetail,
        },
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(
            fleetRepo: _StubFleetRepository(const []),
            bookingRepo: bookingRepo,
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const BookingDetailsScreen(bookingId: 'b1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('TN01AB1234'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('TN01AB1234'), findsWidgets);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(
            fleetRepo: _StubFleetRepository(const []),
            bookingRepo: bookingRepo,
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const BookingDetailsScreen(bookingId: 'b2'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Innova Crysta'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('TN02CD5678'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          overrides: _baseOverrides(
            fleetRepo: _StubFleetRepository(const []),
            bookingRepo: bookingRepo,
          ),
          child: MaterialApp(
            theme: AppTheme.light,
            home: const BookingVehicleScreen(bookingId: 'b3'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('TN03EF9012'), findsNothing);
    },
  );
}
