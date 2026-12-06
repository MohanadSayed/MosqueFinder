import 'package:flutter/material.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/domain/repositories/favorites_repository.dart';

class MosqueViewModel extends ChangeNotifier {
  final MosqueService _mosqueService;
  final FavoritesRepository _favoritesRepository;

  MosqueViewModel(this._mosqueService, this._favoritesRepository);

  /// Empty ViewModel for screens that run before DI is wired (e.g. auth).
  factory MosqueViewModel.empty() => MosqueViewModel._empty();

  MosqueViewModel._empty()
    : _mosqueService = _NoOpMosqueService(),
      _favoritesRepository = _NoOpFavoritesRepo();

  List<Mosque> get mosques => _filteredMosques;

  // The full unfiltered list from the last API call
  List<Mosque> _allMosques = [];

  List<Mosque> _favoriteMosques = [];
  List<Mosque> get favoriteMosques => _favoriteMosques;

  List<Mosque> _savedFavoriteMosques = [];

  List<String> _favoriteIds = [];
  List<String> get favoriteIds => _favoriteIds;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  MosqueFilter _filter = const MosqueFilter();
  MosqueFilter get filter => _filter;
  bool get isNearbyFilterActive =>
      _filter.proximity != null && _filter.proximity! > 0;
  bool get isLargeFilterActive => _filter.sizes.contains(MosqueSize.large);
  bool get isMediumFilterActive => _filter.sizes.contains(MosqueSize.medium);
  bool get isSmallFilterActive => _filter.sizes.contains(MosqueSize.small);
  bool get isFavoritesOnlyActive => _filter.favoritesOnly;

  bool _hasUserLocation = false;
  bool get hasUserLocation => _hasUserLocation;
  double _loadedRadiusKm = 10.0;

  Mosque? _selectedMosque;
  Mosque? get selectedMosque => _selectedMosque;

  /// Returns the color used to draw a mosque marker based on its size.
  Color getMosqueMarkerColor(Mosque mosque) {
    final size = mosque.size;
    if (size == MosqueSize.large) return Colors.red.shade700;
    if (size == MosqueSize.medium) return Colors.orange.shade800;
    if (size == MosqueSize.small) return Colors.green.shade700;
    return Colors.green.shade700;
  }

  double _mapCenterLat = 30.0444; // Cairo by default
  double _mapCenterLon = 31.2357;
  double get mapCenterLat => _mapCenterLat;
  double get mapCenterLon => _mapCenterLon;

  bool _initCalled = false;

  /// Returns the mosque distance in km, computing from the active reference
  /// location when the mosque was loaded without an explicit distance.
  double effectiveDistanceKm(Mosque mosque) {
    if (mosque.distanceKm > 0) return mosque.distanceKm;
    return MosqueService.haversineKm(
      _mapCenterLat,
      _mapCenterLon,
      mosque.latitude,
      mosque.longitude,
    );
  }

  void setProximityFilter(double? km) {
    applyFilter(
      _filter.copyWith(
        proximity: km,
        clearProximity: km == null || km <= 0,
      ),
    );
  }

  void setSizeFilter(MosqueSize? size) {
    applyFilter(
      _filter.copyWith(sizes: size == null ? const {} : {size}),
    );
  }

  void toggleSizeFilter(MosqueSize size) {
    final nextSizes = Set<MosqueSize>.from(_filter.sizes);
    if (!nextSizes.add(size)) {
      nextSizes.remove(size);
    }
    applyFilter(_filter.copyWith(sizes: nextSizes));
  }

  void toggleFavoritesOnly() {
    applyFilter(_filter.copyWith(favoritesOnly: !_filter.favoritesOnly));
  }

  void clearFilters() {
    applyFilter(const MosqueFilter());
  }

  Future<void> applyFilter(MosqueFilter nextFilter) async {
    _filter = nextFilter;
    final filtered = _filteredMosques;
    if (_selectedMosque != null &&
        !filtered.any((m) => m.id == _selectedMosque!.id)) {
      _selectedMosque = null;
    }
    notifyListeners();

    final targetRadius = nextFilter.proximity;
    if (targetRadius != null &&
        _hasUserLocation &&
        targetRadius > _loadedRadiusKm) {
      await fetchNearbyMosques(
        lat: _mapCenterLat,
        lon: _mapCenterLon,
        radiusKm: targetRadius,
      );
    }
  }

  /// Number of mosques matching a candidate filter (for live preview in filter UI).
  int previewFilterCount(MosqueFilter candidate) =>
      applyFilterToList(candidate).length;

  /// Filtered and sorted mosques for display.
  List<Mosque> get _filteredMosques => applyFilterToList(_filter);

  List<Mosque> applyFilterToList(MosqueFilter filter) {
    var result = List<Mosque>.from(_allMosques);

    // When filtering by Favorites Only, include saved mosques not in current viewport
    if (filter.favoritesOnly) {
      final byId = {for (final m in result) m.id: m};
      for (final fav in _savedFavoriteMosques) {
        byId.putIfAbsent(fav.id, () => fav);
      }
      result = byId.values
          .where((m) => _favoriteIds.contains(m.id))
          .toList();
    }

    // Proximity filter (using Haversine fallback when distanceKm == 0)
    if (filter.proximity != null && filter.proximity! > 0) {
      result = result
          .where((m) => effectiveDistanceKm(m) <= filter.proximity!)
          .toList();
    }

    // Size filter (exact match against selected sizes)
    if (filter.sizes.isNotEmpty) {
      result = result.where((m) => filter.sizes.contains(m.size)).toList();
    }

    // Facilities filter
    if (filter.facilities.isNotEmpty) {
      result = result.where((m) {
        final lowerFacilities =
            m.facilities.map((f) => f.toLowerCase()).toList();
        return filter.facilities.every(
          (req) => lowerFacilities.any((f) => f.contains(req.toLowerCase())),
        );
      }).toList();
    }

    // Sort order
    if (filter.sortBy == MosqueSortBy.name) {
      result.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
    } else {
      result.sort(
        (a, b) => effectiveDistanceKm(a).compareTo(effectiveDistanceKm(b)),
      );
    }

    return result;
  }

  /// Called once at app startup. Safe to call multiple times.
  Future<void> init() async {
    if (_initCalled) return;
    _initCalled = true;

    // Load famous mosques immediately so they show on the map right away
    _loadFamousMosques();
    await _refreshFavoritesFromRepo();
    notifyListeners();
  }

  /// Load all famous mosques immediately (no API call needed).
  void _loadFamousMosques() {
    try {
      _allMosques = _mosqueService.getFamousMosques();
      _loadFavorites();
      notifyListeners();
    } catch (_) {
      // Keep current list if something goes wrong
    }
  }

  /// Update mosque distances and reload nearby when user location is known.
  Future<void> relocateUser(double lat, double lon) async {
    _mapCenterLat = lat;
    _mapCenterLon = lon;
    _hasUserLocation = true;
    _selectedMosque = null;
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    final radiusToFetch =
        (_filter.proximity != null && _filter.proximity! > 10.0)
            ? _filter.proximity!
            : 10.0;

    try {
      final result = await _mosqueService.getNearbyMosques(
        latitude: lat,
        longitude: lon,
        radiusKm: radiusToFetch,
      );
      _allMosques = result;
      _loadedRadiusKm = radiusToFetch;
    } catch (e) {
      _errorMessage = 'Could not load live mosque data — showing cached data';
    } finally {
      _isLoading = false;
      _loadFavorites();
      notifyListeners();
    }
  }

  Future<void> fetchNearbyMosques({
    double? lat,
    double? lon,
    double radiusKm = 10,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final useLat = lat ?? _mapCenterLat;
    final useLon = lon ?? _mapCenterLon;

    try {
      final result = await _mosqueService.getNearbyMosques(
        latitude: useLat,
        longitude: useLon,
        radiusKm: radiusKm,
      );
      _allMosques = result;
      _loadedRadiusKm = radiusKm;
    } catch (e) {
      _errorMessage = 'Could not load live mosque data — showing cached data';
      // Keep any previously loaded mosques
    } finally {
      _isLoading = false;
      _loadFavorites();
      notifyListeners();
    }
  }

  Future<void> searchMosques(String query) async {
    if (query.isEmpty) {
      await fetchNearbyMosques();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mosqueService.searchMosques(
        query,
        lat: _mapCenterLat,
        lon: _mapCenterLon,
      );
      _allMosques = result;
    } catch (e) {
      _errorMessage = 'Search failed — please check your connection';
    } finally {
      _isLoading = false;
      _loadFavorites();
      notifyListeners();
    }
  }

  void selectMosque(Mosque mosque) {
    _selectedMosque = mosque;
    notifyListeners();
  }

  void clearSelectedMosque() {
    _selectedMosque = null;
    notifyListeners();
  }

  void setFilter(MosqueFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  Future<void> toggleFavorite(Mosque mosque) async {
    await _favoritesRepository.toggleFavoriteMosque(mosque);
    await _refreshFavoritesFromRepo();
    notifyListeners();
  }

  Future<void> _refreshFavoritesFromRepo() async {
    _savedFavoriteMosques = await _favoritesRepository.getFavoriteMosques();
    if (_savedFavoriteMosques.isNotEmpty) {
      _favoriteIds = _savedFavoriteMosques.map((m) => m.id).toList();
    } else {
      _favoriteIds = await _favoritesRepository.getFavoriteIds();
    }
    _loadFavorites();
  }

  void _loadFavorites() {
    final byId = <String, Mosque>{};
    for (final m in _savedFavoriteMosques) {
      byId[m.id] = m;
    }
    for (final m in _allMosques) {
      if (_favoriteIds.contains(m.id)) {
        byId[m.id] = m;
      }
    }
    _favoriteMosques = byId.values.toList();
  }

  bool isFavorite(String id) => _favoriteIds.contains(id);

  Future<void> setMapCenter(double lat, double lon) async {
    _mapCenterLat = lat;
    _mapCenterLon = lon;
    notifyListeners();
  }

  Future<void> switchUser(String? userEmail) async {
    _favoritesRepository.setCurrentUser(userEmail);
    await _refreshFavoritesFromRepo();
    notifyListeners();
  }

  void dismissError() {
    _errorMessage = null;
    notifyListeners();
  }
}

enum MosqueSortBy { nearest, name }

class MosqueFilter {
  final double? proximity;
  final Set<MosqueSize> sizes;
  final bool favoritesOnly;
  final Set<String> facilities;
  final MosqueSortBy sortBy;

  const MosqueFilter({
    this.proximity,
    this.sizes = const {},
    this.favoritesOnly = false,
    this.facilities = const {},
    this.sortBy = MosqueSortBy.nearest,
  });

  MosqueSize? get size => sizes.length == 1 ? sizes.first : null;

  bool get isActive =>
      (proximity != null && proximity! > 0) ||
      sizes.isNotEmpty ||
      favoritesOnly ||
      facilities.isNotEmpty ||
      sortBy != MosqueSortBy.nearest;

  int get activeCount {
    var count = 0;
    if (proximity != null && proximity! > 0) count++;
    if (sizes.isNotEmpty) count++;
    if (favoritesOnly) count++;
    count += facilities.length;
    if (sortBy != MosqueSortBy.nearest) count++;
    return count;
  }

  MosqueFilter copyWith({
    double? proximity,
    bool clearProximity = false,
    Set<MosqueSize>? sizes,
    bool? favoritesOnly,
    Set<String>? facilities,
    MosqueSortBy? sortBy,
  }) {
    return MosqueFilter(
      proximity: clearProximity ? null : (proximity ?? this.proximity),
      sizes: sizes ?? this.sizes,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      facilities: facilities ?? this.facilities,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  static bool _setsEqual<T>(Set<T> a, Set<T> b) =>
      a.length == b.length && a.containsAll(b);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MosqueFilter &&
          proximity == other.proximity &&
          favoritesOnly == other.favoritesOnly &&
          sortBy == other.sortBy &&
          _setsEqual(sizes, other.sizes) &&
          _setsEqual(facilities, other.facilities);

  @override
  int get hashCode => Object.hash(
    proximity,
    favoritesOnly,
    sortBy,
    Object.hashAllUnordered(sizes),
    Object.hashAllUnordered(facilities),
  );
}

/// No-op implementations for the empty ViewModel used during onboarding/auth.
class _NoOpMosqueService implements MosqueService {
  @override
  List<Mosque> getFamousMosques() => [];

  @override
  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async => [];

  @override
  Future<List<Mosque>> searchMosques(
    String query, {
    double? lat,
    double? lon,
  }) async => [];
}

class _NoOpFavoritesRepo implements FavoritesRepository {
  @override
  void setCurrentUser(String? userEmail) {}
  @override
  Future<List<String>> getFavoriteIds() async => [];
  @override
  Future<List<Mosque>> getFavoriteMosques() async => [];
  @override
  Future<void> toggleFavorite(String id) async {}
  @override
  Future<void> toggleFavoriteMosque(Mosque mosque) async {}
  @override
  Future<bool> isFavorite(String id) async => false;
}
