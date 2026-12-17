import 'package:customer_app/core/routing/route_back_scope.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/home/presentation/widgets/home_exit_scope.dart';
import 'package:customer_app/shared/widgets/app_page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  const question = 'Are you sure you want to exit the app?';
  late List<MethodCall> platformCalls;

  setUp(() {
    platformCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  List<MethodCall> exitRequests() => platformCalls
      .where((call) => call.method == 'SystemNavigator.pop')
      .toList();

  Future<void> mountRoutes(WidgetTester tester, {String startAt = '/'}) async {
    final router = GoRouter(
      initialLocation: startAt,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => HomeExitScope(
            builder: (context, exit) => Scaffold(
              body: Column(
                children: [
                  const Text('Home'),
                  TextButton(onPressed: exit, child: const Text('Exit app')),
                  TextButton(
                    onPressed: () => context.push('/bookings'),
                    child: const Text('Open bookings'),
                  ),
                ],
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/bookings',
          builder: (context, _) => RouteBackScope(
            fallback: '/',
            child: Scaffold(
              appBar: const AppPageHeader(title: Text('Bookings')),
              body: TextButton(
                onPressed: () => context.push('/booking'),
                child: const Text('Open booking details'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/booking',
          builder: (context, _) => const RouteBackScope(
            fallback: '/bookings',
            child: Scaffold(
              appBar: AppPageHeader(title: Text('Booking details')),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Android Home back prompts and No leaves Home open',
    (tester) async {
      await mountRoutes(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(question), findsOneWidget);
      expect(exitRequests(), isEmpty);

      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.text(question), findsNothing);
      expect(exitRequests(), isEmpty);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(exitRequests(), hasLength(1));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'back from details returns to bookings, then Home',
    (tester) async {
      await mountRoutes(tester);
      await tester.tap(find.text('Open bookings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open booking details'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Bookings'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.text(question), findsNothing);
      expect(exitRequests(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'a direct link has a visible back button on iOS',
    (tester) async {
      await mountRoutes(tester, startAt: '/booking');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Bookings'), findsOneWidget);
      expect(exitRequests(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'the iOS edge swipe returns to the previous screen',
    (tester) async {
      await mountRoutes(tester);
      await tester.tap(find.text('Open bookings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open booking details'));
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(1, 250), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Bookings'), findsOneWidget);
      expect(exitRequests(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'iOS exit confirmation explains the Home gesture',
    (tester) async {
      await mountRoutes(tester);
      await tester.tap(find.text('Exit app'));
      await tester.pumpAndSettle();
      expect(find.text(question), findsOneWidget);
      expect(find.textContaining('press the Home button'), findsOneWidget);
      await tester.tap(find.text('Yes'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(exitRequests(), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
