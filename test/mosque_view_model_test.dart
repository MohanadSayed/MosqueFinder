import 'package:flutter_test/flutter_test.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'mocks/mock_favorites_repository.dart';

class MockMosqueService implements MosqueService {
  final List<Mosque> _mockMosques;
  double? lastRequestedRadiusKm;

  MockMosqueService(this._mockMosques);

  @override
  List<Mosque> getFamousMosques() => _mockMosques;

  @override
  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    lastRequestedRadiusKm = radiusKm;
    return _mockMosques;
  }

  @override
  Future<List<Mosque>> searchMosques(
    String query, {
    double? lat,
    double? lon,
  }) async {
    return _mockMosques;
  }
}

void main() {
  group('MosqueViewModel Tests', () {
    test('initial state is empty', () {
      final mosqueService = MockMosqueService([]);
      final favoritesRepository = MockFavoritesRepository();
      final viewModel = MosqueViewModel(mosqueService, favoritesRepository);

      expect(viewModel.mosques, isEmpty);
      expect(viewModel.isLoading, isFalse);
    });

    test('fetchNearbyMosques updates mosques and loading state', () async {
      final mosqueService = MockMosqueService([
        const Mosque(
          id: '1',
          name: 'Test Mosque',
          address: '123 St',
          latitude: 0,
          longitude: 0,
          distanceKm: 0.1,
          isOpen: true,
        ),
      ]);
      final favoritesRepository = MockFavoritesRepository();
      final viewModel = MosqueViewModel(mosqueService, favoritesRepository);

      await viewModel.fetchNearbyMosques();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.mosques.length, 1);
      expect(viewModel.mosques.first.name, 'Test Mosque');
    });

    test(
      'exact size, multi-select sizes, facilities, favorites, distance & sorting filters work accurately',
      () async {
        final sampleMosques = [
          const Mosque(
            id: 'c_large',
            name: 'Zayed Mosque',
            address: 'Cairo',
            latitude: 30.045, // ~0.1km from default Cairo center
            longitude: 31.236,
            distanceKm: 0, // Unknown initially -> computed via Haversine!
            isOpen: true,
            facilities: ['Wheelchair Access', 'Parking', 'Size: Large'],
          ),
          const Mosque(
            id: 'c_medium',
            name: 'Al-Hussein Mosque',
            address: 'Cairo',
            latitude: 30.048,
            longitude: 31.262,
            distanceKm: 2.6,
            isOpen: true,
            facilities: ['Wheelchair Access', 'Size: Medium'],
          ),
          const Mosque(
            id: 'c_small',
            name: 'Local Corner Prayer Hall',
            address: 'Cairo',
            latitude: 30.050,
            longitude: 31.240,
            distanceKm: 0.8,
            isOpen: true,
            facilities: ['Size: Small'],
          ),
          const Mosque(
            id: 'far_aswan',
            name: 'Al-Tabia Mosque',
            address: 'Aswan',
            latitude: 24.0855, // ~680km from Cairo!
            longitude: 32.8988,
            distanceKm: 0,
            isOpen: true,
            facilities: ['Parking', 'Size: Large'],
          ),
        ];

        final viewModel = MosqueViewModel(
          MockMosqueService(sampleMosques),
          MockFavoritesRepository(),
        );
        await viewModel.init();

        // 1. Proximity filter excludes Aswan even when distanceKm was 0!
        viewModel.setProximityFilter(5.0);
        expect(viewModel.mosques.map((m) => m.id).toSet(), {
          'c_large',
          'c_medium',
          'c_small',
        });
        expect(viewModel.filter.activeCount, 1);

        // 2. Large filter matches ONLY Large (never Medium!), and within 5km excludes Aswan
        viewModel.setSizeFilter(MosqueSize.large);
        expect(viewModel.mosques.map((m) => m.id).toList(), ['c_large']);
        expect(viewModel.isLargeFilterActive, isTrue);
        expect(viewModel.isMediumFilterActive, isFalse);

        // 3. Multi-select size filter (Large + Small)
        viewModel.toggleSizeFilter(MosqueSize.small);
        expect(viewModel.mosques.map((m) => m.id).toSet(), {
          'c_large',
          'c_small',
        });

        // 4. Facilities + Sort by Name
        await viewModel.applyFilter(
          const MosqueFilter(
            facilities: {'Wheelchair Access'},
            sortBy: MosqueSortBy.name,
          ),
        );
        expect(viewModel.mosques.map((m) => m.name).toList(), [
          'Al-Hussein Mosque',
          'Zayed Mosque',
        ]);

        // 5. Favorites-only filter + live preview count
        await viewModel.toggleFavorite(sampleMosques[1]);
        expect(
          viewModel.previewFilterCount(const MosqueFilter(favoritesOnly: true)),
          1,
        );
        viewModel.clearFilters();
        viewModel.toggleFavoritesOnly();
        expect(viewModel.mosques.map((m) => m.id).toList(), ['c_medium']);
      },
    );

    test(
      'expanding proximity beyond loaded radius automatically fetches wider radius when user located',
      () async {
        final service = MockMosqueService([]);
        final viewModel = MosqueViewModel(service, MockFavoritesRepository());
        await viewModel.relocateUser(29.955, 31.089);
        expect(service.lastRequestedRadiusKm, 10.0);

        await viewModel.applyFilter(const MosqueFilter(proximity: 20.0));
        expect(service.lastRequestedRadiusKm, 20.0);
      },
    );
  });
}
