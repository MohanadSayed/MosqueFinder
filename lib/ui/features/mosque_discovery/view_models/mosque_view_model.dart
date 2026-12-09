import 'package:flutter/material.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/domain/repositories/favorites_repository.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// State manager for nearby mosques, search, filtering, and user favorites.
class MosqueViewModel extends ChangeNotifier {
  final MosqueService _mosqueService;
  final FavoritesRepository _favoritesRepository;

  MosqueViewModel(this._mosqueService, this._favoritesRepository);

  /// Empty fallback instance for isolated flows (e.g. auth or tests before DI).
  factory MosqueViewModel.empty() => MosqueViewModel._empty();

  MosqueViewModel._empty()
    : _mosqueService = _NoOpMosqueService(),
      _favoritesRepository = _NoOpFavoritesRepo();

  List<Mosque> _allMosques = [];
  List<Mosque> _favoriteMosques = [];
  List<Mosque> _savedFavoriteMosques = [];
  List<String> _favoriteIds = [];

  bool _isLoading = false;
  String? _errorMessage;
  MosqueFilter _filter = const MosqueFilter();
  bool _hasUserLocation = false;
  double _loadedRadiusKm = 10.0;
  Mosque? _selectedMosque;

  double _mapCenterLat = AppConstants.cairoLat;
  double _mapCenterLon = AppConstants.cairoLon;
  bool _initCalled = false;

  // ── Public Getters ──────────────────────────────────────────────────────────

  List<Mosque> get mosques => applyFilterToList(_filter);
  List<Mosque> get favoriteMosques => _favoriteMosques;
  List<String> get favoriteIds => _favoriteIds;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  MosqueFilter get filter => _filter;
  bool get hasUserLocation => _hasUserLocation;
  Mosque? get selectedMosque => _selectedMosque;
  double get mapCenterLat => _mapCenterLat;
  double get mapCenterLon => _mapCenterLon;

  bool get isNearbyFilterActive =>
      _filter.proximity != null && _filter.proximity! > 0;
  bool get isLargeFilterActive => _filter.sizes.contains(MosqueSize.large);
  bool get isMediumFilterActive => _filter.sizes.contains(MosqueSize.medium);
  bool get isSmallFilterActive => _filter.sizes.contains(MosqueSize.small);
  bool get isFavoritesOnlyActive => _filter.favoritesOnly;

  /// Returns the map marker color corresponding to a mosque's size category.
  Color getMosqueMarkerColor(Mosque mosque) {
    switch (mosque.size) {
      case MosqueSize.large:
        return Colors.red.shade700;
      case MosqueSize.medium:
        return Colors.orange.shade800;
      case MosqueSize.small:
        return Colors.green.shade700;
    }
  }

  /// Distance in km, falling back to Haversine from the active map center
  /// when the mosque was loaded without a precomputed distance.
  double effectiveDistanceKm(Mosque mosque) {
    if (mosque.distanceKm > 0) return mosque.distanceKm;
    return MosqueService.haversineKm(
      _mapCenterLat,
      _mapCenterLon,
      mosque.latitude,
      mosque.longitude,
    );
  }

  // ── Filtering & Sorting ─────────────────────────────────────────────────────

  void setProximityFilter(double? km) {
    applyFilter(
      _filter.copyWith(proximity: km, clearProximity: km == null || km <= 0),
    );
  }

  void setSizeFilter(MosqueSize? size) {
    applyFilter(_filter.copyWith(sizes: size == null ? const {} : {size}));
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

  void clearFilters() => applyFilter(const MosqueFilter());

  /// Applies [nextFilter] and widens the live radius fetch if needed.
  Future<void> applyFilter(MosqueFilter nextFilter) async {
    _filter = nextFilter;
    final filtered = applyFilterToList(_filter);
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

  /// Preview match count for a draft filter before committing it.
  int previewFilterCount(MosqueFilter candidate) =>
      applyFilterToList(candidate).length;

  /// Filters and sorts loaded mosques according to [filter].
  List<Mosque> applyFilterToList(MosqueFilter filter) {
    var result = List<Mosque>.from(_allMosques);

    // Include saved favorites outside the active viewport when Favorites Only is on
    if (filter.favoritesOnly) {
      final byId = {for (final m in result) m.id: m};
      for (final fav in _savedFavoriteMosques) {
        byId.putIfAbsent(fav.id, () => fav);
      }
      result = byId.values.where((m) => _favoriteIds.contains(m.id)).toList();
    }

    if (filter.proximity != null && filter.proximity! > 0) {
      result = result
          .where((m) => effectiveDistanceKm(m) <= filter.proximity!)
          .toList();
    }

    if (filter.sizes.isNotEmpty) {
      result = result.where((m) => filter.sizes.contains(m.size)).toList();
    }

    if (filter.facilities.isNotEmpty) {
      result = result.where((m) {
        final lowerFacilities = m.facilities
            .map((f) => f.toLowerCase())
            .toList();
        return filter.facilities.every(
          (req) => lowerFacilities.any((f) => f.contains(req.toLowerCase())),
        );
      }).toList();
    }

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

  // ── Lifecycle & Mosque Fetching ─────────────────────────────────────────────

  /// Loads curated mosques and saved favorites once at startup.
  Future<void> init() async {
    if (_initCalled) return;
    _initCalled = true;

    _loadFamousMosques();
    await _refreshFavoritesFromRepo();
    notifyListeners();
  }

  void _loadFamousMosques() {
    try {
      _allMosques = _mosqueService.getFamousMosques();
      _syncFavoriteMosquesCache();
      notifyListeners();
    } catch (_) {
      // Keep current list on unexpected failure
    }
  }

  /// Updates the active user coordinates and reloads nearby mosques.
  Future<void> relocateUser(double lat, double lon) async {
    _mapCenterLat = lat;
    _mapCenterLon = lon;
    _hasUserLocation = true;
    _selectedMosque = null;

    final radiusToFetch =
        (_filter.proximity != null && _filter.proximity! > 10.0)
        ? _filter.proximity!
        : 10.0;

    await _fetchAndStoreNearby(lat: lat, lon: lon, radiusKm: radiusToFetch);
  }

  Future<void> fetchNearbyMosques({
    double? lat,
    double? lon,
    double radiusKm = 10,
  }) {
    return _fetchAndStoreNearby(
      lat: lat ?? _mapCenterLat,
      lon: lon ?? _mapCenterLon,
      radiusKm: radiusKm,
    );
  }

  Future<void> _fetchAndStoreNearby({
    required double lat,
    required double lon,
    required double radiusKm,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _mosqueService.getNearbyMosques(
        latitude: lat,
        longitude: lon,
        radiusKm: radiusKm,
      );
      _allMosques = result;
      _loadedRadiusKm = radiusKm;
    } catch (_) {
      _errorMessage = 'Could not load live mosque data — showing cached data';
    } finally {
      _isLoading = false;
      _syncFavoriteMosquesCache();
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
      _allMosques = await _mosqueService.searchMosques(
        query,
        lat: _mapCenterLat,
        lon: _mapCenterLon,
      );
    } catch (_) {
      _errorMessage = 'Search failed — please check your connection';
    } finally {
      _isLoading = false;
      _syncFavoriteMosquesCache();
      notifyListeners();
    }
  }

  // ── Selection & Favorites ───────────────────────────────────────────────────

  void selectMosque(Mosque mosque) {
    _selectedMosque = mosque;
    notifyListeners();
  }

  void clearSelectedMosque() {
    _selectedMosque = null;
    notifyListeners();
  }

  Future<void> toggleFavorite(Mosque mosque) async {
    await _favoritesRepository.toggleFavoriteMosque(mosque);
    await _refreshFavoritesFromRepo();
    notifyListeners();
  }

  Future<void> _refreshFavoritesFromRepo() async {
    _savedFavoriteMosques = await _favoritesRepository.getFavoriteMosques();
    _favoriteIds = _savedFavoriteMosques.isNotEmpty
        ? _savedFavoriteMosques.map((m) => m.id).toList()
        : await _favoritesRepository.getFavoriteIds();
    _syncFavoriteMosquesCache();
  }

  void _syncFavoriteMosquesCache() {
    final byId = <String, Mosque>{
      for (final m in _savedFavoriteMosques) m.id: m,
    };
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

  /// Switches the active user scope for saved favorites (or guest when `null`).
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

/// Sort options for displayed mosque results.
enum MosqueSortBy { nearest, name }

/// Immutable filter state shared between the map and search screens.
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
