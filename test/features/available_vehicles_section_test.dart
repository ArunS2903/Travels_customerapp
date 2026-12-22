import 'dart:async';

import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/providers/app_providers.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/fleet/data/fleet_repository.dart';
import 'package:customer_app/features/fleet/models/fleet_vehicle.dart';
import 'package:customer_app/features/home/presentation/widgets/available_vehicles_section.dart';
import 'package:customer_app/shared/models/paginated_result.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The home screen's fleet strip is driven entirely by the API, so each of the
/// four things the API can do to it - stall, fail, return nothing, return
/// vehicles - has to put something sensible on screen. An empty strip that
/// looks identical to a broken one is the failure these tests exist to stop.
class _StubFleetRepository extends FleetRepository {
  _StubFleetRepository(this._result) : super(ApiClient(Dio()));

  /// A completer, so a test can hold the request open and inspect the
  /// loading state before letting it finish.
  final Future<PaginatedResult<FleetVehicle>> Function() _result;

  @override
  Future<PaginatedResult<FleetVehicle>> fetchVehicles({
    String? category,
    bool availableOnly = true,
    int page = 1,
    int limit = 20,
    CancelToken? cancelToken,
  }) => _result();
}

FleetVehicle vehicle({
  required String id,
  required String name,
  bool isAvailable = true,
}) => FleetVehicle(
      id: id,
      name: name,
      brand: 'Toyota',
      model: 'Innova',
      year: 2022,
      category: 'suv',
      seatingCapacity: 7,
      fuelType: 'diesel',
      transmission: 'manual',
      pricePerDay: 3500,
      currencySymbol: '₹',
      isAvailable: isAvailable,
      availabilityStatus: isAvailable ? 'available' : 'booked',
    );

PaginatedResult<FleetVehicle> page(List<FleetVehicle> items) =>
    PaginatedResult(
      items: items,
      page: 1,
      limit: 50,
      total: items.length,
      hasMore: false,
    );

Future<void> pumpSection(
  WidgetTester tester,
  Future<PaginatedResult<FleetVehicle>> Function() result,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fleetRepositoryProvider.overrideWithValue(_StubFleetRepository(result)),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: AvailableVehiclesSection(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the vehicles the API returns', (tester) async {
    await pumpSection(
      tester,
      () async => page([
        vehicle(id: '1', name: 'Innova Crysta'),
        vehicle(id: '2', name: 'Swift Dzire'),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Available Vehicles'), findsOneWidget);
    expect(find.text('Innova Crysta'), findsOneWidget);
    expect(find.text('Swift Dzire'), findsOneWidget);
    // Details the card promises to carry.
    expect(find.textContaining('7 seats'), findsWidgets);
    expect(find.text('Available'), findsWidgets);
  });

  testWidgets('a vehicle already out is not offered as available',
      (tester) async {
    await pumpSection(
      tester,
      () async => page([
        vehicle(id: '1', name: 'Free Car'),
        vehicle(id: '2', name: 'Taken Car', isAvailable: false),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Free Car'), findsOneWidget);
    expect(find.text('Taken Car'), findsNothing);
  });

  testWidgets('shows a loading state while the request is in flight',
      (tester) async {
    // Never completes during the test, so the loading state is observable.
    await pumpSection(tester, () => Completer<PaginatedResult<FleetVehicle>>().future);
    await tester.pump();

    // The strip holds its height rather than collapsing, so the page below
    // does not jump when the vehicles land.
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('explains itself when nothing is free', (tester) async {
    await pumpSection(tester, () async => page([]));
    await tester.pumpAndSettle();

    expect(find.text('No vehicles free right now'), findsOneWidget);
    expect(find.textContaining('Every vehicle is currently out'), findsOneWidget);
  });

  testWidgets('surfaces the failure and offers a retry that refetches',
      (tester) async {
    var calls = 0;
    await pumpSection(tester, () async {
      calls++;
      // Fail first, succeed on the retry, so the button is shown to do
      // something rather than merely to exist.
      if (calls == 1) throw Exception('network down');
      return page([vehicle(id: '1', name: 'Innova Crysta')]);
    });
    await tester.pumpAndSettle();

    expect(calls, 1);
    // A failure must not be mistaken for "nothing is free".
    expect(find.text('No vehicles free right now'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Innova Crysta'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
}
