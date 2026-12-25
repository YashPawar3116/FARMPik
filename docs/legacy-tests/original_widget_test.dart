// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'package:farm_pik/main.dart';
import 'package:farm_pik/map/widgets/market_route_palette.dart';
import 'package:farm_pik/map/widgets/market_routes_map_widget.dart';
import 'package:farm_pik/models/vehicle.dart';
import 'package:farm_pik/screens/home_screen.dart';
import 'package:farm_pik/screens/market_comparison_screen.dart';
import 'package:farm_pik/screens/buyer_profile_screen.dart';
import 'package:farm_pik/services/api_service.dart';
import 'package:farm_pik/services/location_service.dart';

void main() {
  test('market routes use a distinct color for each of seven markets', () {
    final markets = List.generate(
      7,
      (index) => MarketQuote(
        name: 'Market $index',
        district: 'Pune',
        distanceKm: index + 1,
        durationMin: index + 1,
        pricePerQuintal: 1000,
        transportCost: 100,
        netProfit: 10000,
        priceHistory: const [],
      ),
    );
    final colors = {
      for (var index = 0; index < markets.length; index++)
        MarketRoutePalette.mapColorFor(markets, index),
    };

    expect(colors, hasLength(markets.length));
  });

  testWidgets('market results fit a phone-width viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String dateLabel(DateTime date) =>
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final today = DateTime.now();
    final best = MarketQuote(
      name: 'Junnar',
      district: 'Pune',
      distanceKm: 93.29,
      durationMin: 84.8,
      pricePerQuintal: 4200,
      transportCost: 3545,
      netProfit: 227455,
      priceHistory: [
        PricePoint(
          label: dateLabel(today.subtract(const Duration(days: 2))),
          price: 4200,
        ),
        PricePoint(
          label: dateLabel(today.subtract(const Duration(days: 1))),
          price: 4200,
        ),
      ],
    );
    final nearby = MarketQuote(
      name: 'Pune',
      district: 'Pune',
      distanceKm: 4.7,
      durationMin: 12,
      pricePerQuintal: 2700,
      transportCost: 180,
      netProfit: 148320,
      priceHistory: [PricePoint(label: dateLabel(today), price: 2700)],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: MarketResultsScreen(
          crop: 'Onion',
          quantity: 55,
          result: MarketSearchResult(
            markets: [best, nearby],
            fetchedAt: '2026-11-06T00:00:00Z',
          ),
          origin: const FarmLocation(latitude: 18.52, longitude: 73.85),
          vehicle: const Vehicle(
            type: 'Tractor',
            mileageKmPerLitre: 5,
            fuelType: 'diesel',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Price Trend'), findsNWidgets(2));
    expect(find.text('All live price observations (3)'), findsOneWidget);
    expect(find.text('₹2.7k/Q'), findsOneWidget);
    expect(find.text('Best Profit'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/background.png')),
      findsOneWidget,
    );
    expect(find.text('Selected route · Junnar'), findsOneWidget);
    expect(find.byType(MarketRoutesMapWidget), findsOneWidget);
    final map = tester.widget<MapLibreMap>(find.byType(MapLibreMap));
    expect(map.zoomGesturesEnabled, isTrue);
    expect(map.scrollGesturesEnabled, isTrue);
    expect(find.text('Other Nearby Markets'), findsNothing);
    expect(tester.takeException(), isNull);

    final nearbyRoute = find.byKey(const ValueKey('market-route-Pune'));
    await tester.ensureVisible(nearbyRoute);
    await tester.pumpAndSettle();
    await tester.tap(nearbyRoute);
    await tester.pumpAndSettle();
    expect(find.text('Selected route · Pune'), findsOneWidget);

    await tester.ensureVisible(find.text('Compare'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Market Details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Market Details'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('device location dialog closes without controller errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MarketComparisonScreen(initialCrop: 'Onion')),
    );
    await tester.pumpAndSettle();

    final locationLabel = find.text('Farm Location');
    await tester.ensureVisible(locationLabel);
    await tester.tap(locationLabel);
    await tester.pumpAndSettle();
    final deviceLocationButton = find.widgetWithText(
      TextButton,
      'Use device location',
    );
    await tester.ensureVisible(deviceLocationButton);
    await tester.tap(deviceLocationButton);
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('comparison dashboard shows the selected crop', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MarketComparisonScreen(initialCrop: 'Onion')),
    );

    expect(find.text('Onion selected'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/Marketbg1.png')),
      findsOneWidget,
    );

    final tomatoCard = find.text('Tomato');
    await tester.ensureVisible(tomatoCard);
    await tester.tap(tomatoCard);
    await tester.pumpAndSettle();

    expect(find.text('Tomato selected'), findsOneWidget);
  });

  testWidgets('supply chain tab opens clickable feature tiles', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('navigation-supply-chain')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Routes'), findsNothing);
    expect(find.text('Analytics'), findsNothing);
    expect(find.text('Create Lot'), findsOneWidget);
    expect(find.text('About Schemes'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/supply/Schemes.png')),
      findsOneWidget,
    );
    for (final title in const ['Track Orders', 'Payments & Settlement']) {
      final tileMaterial = find
          .ancestor(of: find.text(title), matching: find.byType(Material))
          .first;
      expect(
        tester.widget<Material>(tileMaterial).color,
        const Color(0xFF438B3D),
      );
      expect(tester.widget<Text>(find.text(title)).style?.color, Colors.white);
    }

    for (final feature in const [
      'Create Lot',
      'Farmer Groups',
      'About Schemes',
      'Book Transport',
      'Find Buyers',
      'Track Orders',
      'Payments & Settlement',
      'FPO Services',
    ]) {
      final tile = find.text(feature).first;
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      if (feature == 'Create Lot') {
        await tester.pumpAndSettle();
        expect(find.text('Create Your Lot'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      } else if (feature == 'Book Transport') {
        await tester.pumpAndSettle();
        expect(find.text('Logistics'), findsOneWidget);
        expect(find.text('No transport requests yet'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('No active trips'),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('No active trips'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('No transport quotes'),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('No transport quotes'), findsOneWidget);
        expect(
          find.image(const AssetImage('assets/images/background3.png')),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      } else if (feature == 'Find Buyers') {
        await tester.pumpAndSettle();
        expect(find.text('Buyer requirements'), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
      } else {
        await tester.pumpAndSettle();
        expect(find.text(feature), findsNWidgets(2));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
      }
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('Create Lot captures details and advances to quality', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byKey(const ValueKey('navigation-supply-chain')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Lot').first);
    await tester.pumpAndSettle();

    expect(find.text('Create Your Lot'), findsOneWidget);
    expect(find.text('List Your Produce'), findsNothing);
    expect(find.text('Crop category'), findsOneWidget);
    final categoryDropdown = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(categoryDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cereals & Millets').last);
    await tester.pumpAndSettle();
    expect(find.text('Sweet Corn'), findsOneWidget);
    await tester.tap(categoryDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vegetables').last);
    await tester.pumpAndSettle();
    expect(find.text('Onion'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -550));
    await tester.pumpAndSettle();
    expect(find.text('Ready-to-sell date'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Farm location'), findsOneWidget);

    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    final locationDialog = find.byType(AlertDialog);
    final coordinateFields = find.descendant(
      of: locationDialog,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(coordinateFields.at(0), '18.52');
    await tester.enterText(coordinateFields.at(1), '73.85');
    await tester.tap(
      find.descendant(of: locationDialog, matching: find.text('Use location')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);

    final dateField = find.ancestor(
      of: find.text('Select date'),
      matching: find.byType(TextFormField),
    );
    await tester.ensureVisible(dateField);
    await tester.tap(dateField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Quality Details'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Add Photos (0/4)'), findsOneWidget);
    expect(find.text('Publish Produce'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile role opens farmer profile with crop groups', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byKey(const ValueKey('navigation-supply-chain')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('supply-profile-button')));
    await tester.pumpAndSettle();

    expect(find.text('Choose your role'), findsOneWidget);
    await tester.tap(find.text('Farmer').last);
    await tester.pumpAndSettle();

    expect(find.text('Complete your profile'), findsOneWidget);
    expect(find.text('Personal & Location'), findsNWidgets(2));
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Phone number'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Demo Farmer');
    await tester.enterText(fields.at(1), '9000026193');
    final districtDropdown = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(districtDropdown);
    await tester.tap(districtDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ahilyanagar').last);
    await tester.pumpAndSettle();
    final talukaDropdown = find.byType(DropdownButtonFormField<String>).last;
    await tester.ensureVisible(talukaDropdown);
    await tester.tap(talukaDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nagar').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), 'Demo Village');
    await tester.ensureVisible(find.text('Save & Continue'));
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Farm Profile'), findsNWidgets(2));
    expect(find.text('Search crops...'), findsOneWidget);
    final cropSearch = find.byType(TextField).first;
    await tester.enterText(cropSearch, 'Onion');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Onion'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, 'Onion'))
          .backgroundColor,
      Colors.white,
    );
    await tester.enterText(cropSearch, 'Tomato');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Tomato'));
    await tester.pumpAndSettle();
    await tester.enterText(cropSearch, '');
    await tester.pumpAndSettle();
    expect(find.text('Onion'), findsOneWidget);
    expect(find.text('Tomato'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('buyer role opens profile with buyer background', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byKey(const ValueKey('navigation-supply-chain')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('supply-profile-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buyer').last);
    await tester.pumpAndSettle();

    expect(find.text('Complete your profile'), findsOneWidget);
    expect(find.text('Business Identity'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/background2.png')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('buyer requirement is created from entered values only', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: BuyerHomeScreen(businessName: 'Test Foods')),
    );
    expect(find.text('No requirements yet'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/background2.png')),
      findsOneWidget,
    );

    await tester.tap(find.text('Add Requirement'));
    await tester.pumpAndSettle();
    expect(find.text('Requirement details'), findsOneWidget);

    final dropdowns = find.byType(DropdownButtonFormField<String>);
    await tester.tap(dropdowns.at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vegetables').last);
    await tester.pumpAndSettle();
    await tester.tap(dropdowns.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Onion').last);
    await tester.pumpAndSettle();
    await tester.tap(dropdowns.at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grade A').last);
    await tester.pumpAndSettle();
    await tester.tap(dropdowns.at(4));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Akola').last);
    await tester.pumpAndSettle();
    await tester.tap(dropdowns.at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quintal').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), '12');
    await tester.enterText(find.byType(TextFormField).at(1), 'Pune');
    await tester.drag(
      find.byKey(const ValueKey('buyer-requirement-scroll')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Select required-by date'));
    await tester.tap(find.text('Select required-by date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Requirement'));
    await tester.pumpAndSettle();
    expect(find.text('Requirement preview'), findsOneWidget);
    expect(find.text('12 Quintal'), findsOneWidget);
    expect(find.text('Pune, Akola'), findsOneWidget);
    expect(
      find.text('Preview only. This requirement has not been published.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('No requirements yet'), findsNothing);
    expect(find.text('Onion'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Find Buyers opens the requirement creation flow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byKey(const ValueKey('navigation-supply-chain')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find Buyers').first);
    await tester.pumpAndSettle();

    expect(find.text('Buyer requirements'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('create-buyer-requirement')),
      findsOneWidget,
    );
    expect(
      find.text(
        'UI preview: requirements and offers stay only while this page is open; they are not published online.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('create-buyer-requirement')));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 8 · Basics'), findsOneWidget);
    await tester.tap(find.text('Multiple crops'));
    await tester.tap(find.byKey(const ValueKey('requirement-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('add-another-crop')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add-another-crop')));
    await tester.pumpAndSettle();
    expect(find.text('Crop 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('requirement-next')));
    await tester.pumpAndSettle();
    expect(find.text('Select a crop for every crop item.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transport request uses entered shipment details', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    await tester.tap(find.byKey(const ValueKey('navigation-supply-chain')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Book Transport').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create transport request'));
    await tester.pumpAndSettle();

    final dropdowns = find.byType(DropdownButtonFormField<String>);
    await tester.tap(dropdowns.first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Onion'),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Onion').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(dropdowns.at(1));
    await tester.tap(dropdowns.at(1));
    await tester.pumpAndSettle();
    expect(dropdowns, findsNWidgets(2));
    expect(find.text('Quintal'), findsOneWidget);
    await tester.tap(find.text('Quintal').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '8');
    await tester.enterText(fields.at(1), 'Farm, Nashik');
    await tester.enterText(fields.at(2), 'Market, Pune');
    await tester.ensureVisible(find.text('Select pickup date'));
    await tester.tap(find.text('Select pickup date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save details'));
    await tester.pumpAndSettle();

    expect(find.text('Onion · 8 Quintal'), findsOneWidget);
    expect(find.text('Farm, Nashik → Market, Pune'), findsOneWidget);
    expect(find.textContaining('TRP-'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('intro quote leads to the dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FarmPikApp());

    expect(
      find.image(
        const AssetImage('assets/images/farmpik_intro_background.png'),
      ),
      findsOneWidget,
    );
    expect(find.text('FARMPik'), findsOneWidget);
    expect(find.text('Every'), findsOneWidget);
    expect(find.text('Harvest'), findsOneWidget);
    expect(find.text('Deserves its'), findsOneWidget);
    expect(find.text('BEST MARKET'), findsOneWidget);

    expect(find.byType(ImageFiltered), findsNothing);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ImageFiltered), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1600));
    final waterPaint = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.painter.runtimeType.toString().contains('WaterFlowPainter'),
    );
    expect(waterPaint, findsOneWidget);
    final firstWaterPainter = tester.widget<CustomPaint>(waterPaint).painter;
    await tester.pump(const Duration(milliseconds: 1000));
    final nextWaterPainter = tester.widget<CustomPaint>(waterPaint).painter;
    expect(identical(firstWaterPainter, nextWaterPainter), isFalse);
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    expect(find.text('Market Intelligence'), findsOneWidget);
    expect(find.text('Compare\nMarkets'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/Dashbboard1.png')),
      findsOneWidget,
    );
    expect(find.text('Find\nBest Route'), findsNothing);
    expect(find.text('Check\nPrice Trend'), findsNothing);
    expect(find.text('Saved\nPlans'), findsOneWidget);
    expect(find.text('Your Recent Search'), findsNothing);
    final compareAction = find.text('Compare\nMarkets');
    final pressAnimation = find.ancestor(
      of: compareAction,
      matching: find.byType(AnimatedScale),
    );
    final gesture = await tester.startGesture(tester.getCenter(compareAction));
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.widget<AnimatedScale>(pressAnimation).scale, lessThan(1));
    await gesture.cancel();
    await tester.pumpAndSettle();
    final dashboardImage = find.byKey(const ValueKey('dashboard-hero-image'));
    expect(
      tester.getRect(dashboardImage).right,
      closeTo(MediaQuery.sizeOf(tester.element(dashboardImage)).width, 0.1),
    );
  });
}
