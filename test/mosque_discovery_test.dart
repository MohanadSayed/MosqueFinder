import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/views/map_screen.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_filter_sheet.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'mocks/mock_favorites_repository.dart';

class MockMosqueService implements MosqueService {
  final List<Mosque> _items;

  MockMosqueService([
    this._items = const [
      Mosque(
        id: '1',
        name: 'Test Mosque',
        address: '123 St',
        latitude: 30.0444,
        longitude: 31.2357,
        distanceKm: 0.5,
        isOpen: true,
        facilities: ['Size: Large'],
      ),
      Mosque(
        id: '2',
        name: 'Small Prayer Hall',
        address: '456 St',
        latitude: 30.0500,
        longitude: 31.2400,
        distanceKm: 1.5,
        isOpen: true,
        facilities: ['Size: Small'],
      ),
    ],
  ]);

  @override
  List<Mosque> getFamousMosques() => _items;

  @override
  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    return _items;
  }

  @override
  Future<List<Mosque>> searchMosques(
    String query, {
    double? lat,
    double? lon,
  }) async {
    return _items;
  }
}

void main() {
  testWidgets('MapScreen shows without error', (WidgetTester tester) async {
    final mosqueService = MockMosqueService([]);
    final favoritesRepository = MockFavoritesRepository();
    final viewModel = MosqueViewModel(mosqueService, favoritesRepository);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en')],
        home: MapScreen(viewModel: viewModel),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(MapScreen), findsOneWidget);
  });

  testWidgets(
    'MosqueFilterButton opens sheet, stages draft preview, and commits on Apply',
    (WidgetTester tester) async {
      final viewModel = MosqueViewModel(
        MockMosqueService(),
        MockFavoritesRepository(),
      );
      await viewModel.init();
      expect(viewModel.mosques.length, 2);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: Scaffold(
            body: Center(child: MosqueFilterButton(viewModel: viewModel)),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.tune));
      await tester.pumpAndSettle();

      expect(find.byType(MosqueFilterSheet), findsOneWidget);
      expect(find.text('Apply (2)'), findsOneWidget);

      await tester.tap(find.text('Large'));
      await tester.pumpAndSettle();

      // Draft previews 1 match without mutating active list before Apply
      expect(find.text('Apply (1)'), findsOneWidget);
      expect(viewModel.mosques.length, 2);

      await tester.tap(find.text('Apply (1)'));
      await tester.pumpAndSettle();

      expect(viewModel.mosques.length, 1);
      expect(viewModel.mosques.first.name, 'Test Mosque');
      expect(
        find.text('1'),
        findsOneWidget,
      ); // Active filter badge on MosqueFilterButton
    },
  );

  testWidgets(
    'MapScreen omits 5km quick chip outside and keeps location/zoom buttons fixed without overlapping selected mosque card',
    (WidgetTester tester) async {
      final viewModel = MosqueViewModel(
        MockMosqueService(),
        MockFavoritesRepository(),
      );
      await viewModel.init();

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: MapScreen(viewModel: viewModel),
        ),
      );
      await tester.pumpAndSettle();

      // Outside quick filter row should not show <= 5 km
      expect(find.text('≤ 5 km'), findsNothing);
      expect(find.text('Large'), findsOneWidget);

      final locateBefore = tester.getRect(find.byTooltip('My Location'));
      final zoomInBefore = tester.getRect(find.byTooltip('Zoom In'));
      final zoomOutBefore = tester.getRect(find.byTooltip('Zoom Out'));

      viewModel.selectMosque(viewModel.mosques.first);
      await tester.pumpAndSettle();

      final locateAfter = tester.getRect(find.byTooltip('My Location'));
      final zoomInAfter = tester.getRect(find.byTooltip('Zoom In'));
      final zoomOutAfter = tester.getRect(find.byTooltip('Zoom Out'));
      final cardRect = tester.getRect(find.text('View Details'));

      // Controls do not shift when selecting a mosque
      expect(locateAfter, locateBefore);
      expect(zoomInAfter, zoomInBefore);
      expect(zoomOutAfter, zoomOutBefore);

      // Selected mosque card sits cleanly above the controls (lower y = higher on screen)
      expect(cardRect.bottom, lessThan(zoomInAfter.top));
      expect(cardRect.bottom, lessThan(locateAfter.top));
    },
  );
}
