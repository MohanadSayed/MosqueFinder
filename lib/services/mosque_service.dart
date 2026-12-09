import 'dart:convert';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/services/known_mosques_egypt.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Queries OpenStreetMap backends (Overpass -> Nominatim -> Photon) for mosques,
/// falling back gracefully to curated Egyptian landmarks when offline.
class MosqueService {
  final Dio _dio;

  MosqueService(this._dio);

  static const List<String> _overpassEndpoints = [
    AppConstants.overpassUrl,
    'https://overpass.private.coffee/api/interpreter',
  ];

  // Keywords used to filter out non-Muslim places of worship when OSM lacks religion tags
  static const List<String> _nonMuslimKeywords = [
    'church',
    'cathedral',
    'chapel',
    'synagogue',
    'temple',
    'monastery',
    'saint ',
    'st. ',
    'كنيسة',
    'كاتدرائية',
    'دير',
    'كنيس',
    'معبد',
    'القديس',
    'العذراء',
    'مارجرجس',
    'مار جرجس',
    'مارمرقس',
    'مار مرقس',
  ];

  static final RegExp _arabicRegex = RegExp(r'[\u0600-\u06FF]');

  Map<String, String> _osmHeaders() => {
    if (!kIsWeb) 'User-Agent': 'MosqueFinderApp/1.0',
    'Accept': 'application/json',
  };

  /// Infers mosque size (`Large`, `Medium`, or `Small`) from OSM tags or name cues.
  static String inferSizeCategory({
    Object? buildingLevelsRaw,
    Object? capacityRaw,
    required String name,
    String? nameAr,
  }) {
    final parsedLevels = int.tryParse(buildingLevelsRaw?.toString() ?? '');
    if (parsedLevels != null) {
      if (parsedLevels > 2) return 'Large';
      return parsedLevels == 2 ? 'Medium' : 'Small';
    }

    final parsedCapacity = int.tryParse(capacityRaw?.toString() ?? '');
    if (parsedCapacity != null) {
      if (parsedCapacity >= 500) return 'Large';
      return parsedCapacity >= 150 ? 'Medium' : 'Small';
    }

    final combined = '${name.toLowerCase()} ${(nameAr ?? '').toLowerCase()}';
    const smallMarkers = [
      'زاوية',
      'مصلى',
      'مصلّى',
      'prayer room',
      'prayer hall',
      'musalla',
      'zawiya',
    ];
    if (smallMarkers.any(combined.contains)) return 'Small';

    const largeMarkers = [
      'الجامع الكبير',
      'المسجد الكبير',
      'الأزهر',
      'المركز الإسلامي',
      'grand mosque',
      'islamic center',
    ];
    if (largeMarkers.any(combined.contains)) return 'Large';

    return 'Medium';
  }

  /// Computes great-circle distance in kilometers between two coordinates.
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLon = (lon2 - lon1) * math.pi / 180.0;
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  /// Returns curated Egyptian mosques for instant initial map rendering.
  List<Mosque> getFamousMosques() =>
      knownMosquesEgypt.map((m) => _knownMosqueToEntity(m, 0)).toList();

  /// Fetches mosques near ([latitude], [longitude]) with a multi-provider fallback chain.
  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 10.0,
  }) async {
    final effectiveRadiusKm = radiusKm.clamp(1.0, 25.0);

    // 1. Overpass API (fastest structured OSM query)
    final overpass = await _fetchFromOverpass(
      latitude: latitude,
      longitude: longitude,
      radiusKm: effectiveRadiusKm,
    );
    if (overpass.isNotEmpty) return _dedupeAndSort(overpass);

    // 2. Nominatim bounded search (resilient when Overpass mirrors return 502/504)
    final nominatim = await _fetchFromNominatim(
      latitude: latitude,
      longitude: longitude,
      radiusKm: effectiveRadiusKm,
    );
    if (nominatim.isNotEmpty) return _dedupeAndSort(nominatim);

    // 3. Photon OpenStreetMap search
    final photon = await _fetchFromPhoton(
      latitude: latitude,
      longitude: longitude,
      radiusKm: effectiveRadiusKm,
    );
    if (photon.isNotEmpty) return _dedupeAndSort(photon);

    // 4. Offline curated fallback
    return _getKnownMosquesNearBy(latitude, longitude);
  }

  /// Searches mosques by Arabic or English name near ([lat], [lon]) or Cairo.
  Future<List<Mosque>> searchMosques(
    String query, {
    double? lat,
    double? lon,
  }) async {
    final refLat = lat ?? AppConstants.cairoLat;
    final refLon = lon ?? AppConstants.cairoLon;
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      return getNearbyMosques(latitude: refLat, longitude: refLon);
    }

    final lower = trimmed.toLowerCase();
    final localMatches = knownMosquesEgypt
        .where((m) {
          final name = (m['name'] as String).toLowerCase();
          final nameAr = (m['name_ar'] as String? ?? '').toLowerCase();
          final address = (m['address'] as String).toLowerCase();
          return name.contains(lower) ||
              nameAr.contains(lower) ||
              address.contains(lower);
        })
        .map(
          (m) => _knownMosqueToEntity(
            m,
            haversineKm(
              refLat,
              refLon,
              m['latitude'] as double,
              m['longitude'] as double,
            ),
          ),
        )
        .toList();

    final liveMatches = await _searchLiveMosques(trimmed, refLat, refLon);
    if (liveMatches.isEmpty && localMatches.isEmpty) return [];
    return _dedupeAndSort([...liveMatches, ...localMatches]);
  }

  // ── Overpass Queries ────────────────────────────────────────────────────────

  Future<List<Mosque>> _fetchFromOverpass({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    final radiusMeters = (radiusKm * 1000).toInt();
    final query =
        '''
[out:json][timeout:6];
(
  nwr["amenity"="place_of_worship"]["religion"="muslim"](around:$radiusMeters,$latitude,$longitude);
  nwr["building"="mosque"](around:$radiusMeters,$latitude,$longitude);
);
out center 150;
''';
    return _postOverpass(query, latitude, longitude);
  }

  Future<List<Mosque>> _searchByOverpassNear(
    String query,
    double lat,
    double lon,
  ) {
    final escapedQuery = query.replaceAll('"', r'\"');
    final overpassQuery =
        '''
[out:json][timeout:6];
(
  nwr["amenity"="place_of_worship"]["name"(~"$escapedQuery",i)](around:20000,$lat,$lon);
);
out center 50;
''';
    return _postOverpass(overpassQuery, lat, lon);
  }

  Future<List<Mosque>> _postOverpass(
    String query,
    double refLat,
    double refLon,
  ) async {
    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await _dio
            .post(
              endpoint,
              data: {'data': query},
              options: Options(
                contentType: Headers.formUrlEncodedContentType,
                headers: _osmHeaders(),
                receiveTimeout: const Duration(seconds: 6),
                sendTimeout: const Duration(seconds: 4),
              ),
            )
            .timeout(const Duration(seconds: 8));

        if (response.statusCode == 200 && response.data != null) {
          final data = _decodeJsonMap(response.data);
          final elements = data?['elements'] as List<dynamic>? ?? [];
          if (elements.isNotEmpty) {
            return _parseOverpassElements(elements, refLat, refLon);
          }
        }
      } catch (_) {
        // Try next mirror
      }
    }
    return [];
  }

  // ── Nominatim Queries ───────────────────────────────────────────────────────

  Future<List<Mosque>> _fetchFromNominatim({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    // Query a tight inner box first so close mosques aren't crowded out by limit=50
    final tightRadius = math.min(radiusKm, 3.5);
    final results = <Mosque>[
      ...await _queryNominatimBox(
        latitude: latitude,
        longitude: longitude,
        boxRadiusKm: tightRadius,
      ),
    ];

    if (radiusKm > 3.5 && results.length < 20) {
      results.addAll(
        await _queryNominatimBox(
          latitude: latitude,
          longitude: longitude,
          boxRadiusKm: radiusKm,
        ),
      );
    }

    return results.where((m) => m.distanceKm <= radiusKm + 1.0).toList();
  }

  Future<List<Mosque>> _queryNominatimBox({
    required double latitude,
    required double longitude,
    required double boxRadiusKm,
  }) async {
    final box = _boundingBox(latitude, longitude, boxRadiusKm);
    final viewbox = '${box.minLon},${box.maxLat},${box.maxLon},${box.minLat}';

    try {
      final response = await _dio
          .get(
            '${AppConstants.nominatimUrl}/search',
            queryParameters: {
              'amenity': 'place_of_worship',
              'format': 'json',
              'limit': '50',
              'bounded': '1',
              'viewbox': viewbox,
              'addressdetails': '1',
              'extratags': '1',
              'namedetails': '1',
            },
            options: Options(
              headers: _osmHeaders(),
              receiveTimeout: const Duration(seconds: 8),
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.data != null) {
        final list = _decodeJsonList(response.data);
        if (list == null) return [];

        return [
          for (final raw in list.whereType<Map<String, dynamic>>())
            ?_parseNominatimItem(raw, latitude, longitude),
        ];
      }
    } catch (_) {
      // Fall through to Photon
    }
    return [];
  }

  // ── Photon & Live Search ────────────────────────────────────────────────────

  Future<List<Mosque>> _fetchFromPhoton({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    final box = _boundingBox(latitude, longitude, radiusKm);
    final bbox = '${box.minLon},${box.minLat},${box.maxLon},${box.maxLat}';
    final collected = <Mosque>[];

    for (final q in const ['مسجد', 'mosque']) {
      try {
        final response = await _dio
            .get(
              AppConstants.photonUrl,
              queryParameters: {
                'q': q,
                'lat': latitude.toString(),
                'lon': longitude.toString(),
                'limit': '40',
                'osm_tag': 'amenity:place_of_worship',
                'bbox': bbox,
              },
              options: Options(
                headers: _osmHeaders(),
                receiveTimeout: const Duration(seconds: 8),
              ),
            )
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200 && response.data != null) {
          final data = _decodeJsonMap(response.data);
          final features = data?['features'] as List<dynamic>? ?? [];
          for (final f in features.whereType<Map<String, dynamic>>()) {
            final parsed = _parsePhotonFeature(f, latitude, longitude);
            if (parsed != null && parsed.distanceKm <= radiusKm + 1.0) {
              collected.add(parsed);
            }
          }
        }
      } catch (_) {
        // Continue to next keyword
      }
    }
    return collected;
  }

  Future<List<Mosque>> _searchLiveMosques(
    String query,
    double refLat,
    double refLon,
  ) async {
    try {
      final response = await _dio
          .get(
            '${AppConstants.nominatimUrl}/search',
            queryParameters: {
              'q': query,
              'format': 'json',
              'limit': '25',
              'countrycodes': 'eg',
              'addressdetails': '1',
              'extratags': '1',
              'namedetails': '1',
            },
            options: Options(
              headers: _osmHeaders(),
              receiveTimeout: const Duration(seconds: 8),
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.data != null) {
        final list = _decodeJsonList(response.data);
        if (list != null) {
          final mosques = <Mosque>[];
          for (final raw in list.whereType<Map<String, dynamic>>()) {
            final cls = raw['class']?.toString();
            final type = raw['type']?.toString();
            final extratags = raw['extratags'] as Map<String, dynamic>? ?? {};
            final isMosqueEntry =
                (cls == 'amenity' && type == 'place_of_worship') ||
                extratags['building'] == 'mosque' ||
                extratags['religion'] == 'muslim';
            if (!isMosqueEntry) continue;
            final parsed = _parseNominatimItem(raw, refLat, refLon);
            if (parsed != null) mosques.add(parsed);
          }
          if (mosques.isNotEmpty) return mosques;
        }
      }
    } catch (_) {
      // Fall through to Photon
    }

    try {
      final response = await _dio
          .get(
            AppConstants.photonUrl,
            queryParameters: {
              'q': query,
              'lat': refLat.toString(),
              'lon': refLon.toString(),
              'limit': '25',
              'osm_tag': 'amenity:place_of_worship',
            },
            options: Options(
              headers: _osmHeaders(),
              receiveTimeout: const Duration(seconds: 8),
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.data != null) {
        final data = _decodeJsonMap(response.data);
        final features = data?['features'] as List<dynamic>? ?? [];
        return [
          for (final f in features.whereType<Map<String, dynamic>>())
            ?_parsePhotonFeature(f, refLat, refLon),
        ];
      }
    } catch (_) {
      // Fall through to Overpass name search
    }

    return _searchByOverpassNear(query, refLat, refLon);
  }

  // ── Response Parsers ────────────────────────────────────────────────────────

  List<Mosque> _parseOverpassElements(
    List<dynamic> elements,
    double refLat,
    double refLon,
  ) {
    return elements.map((e) {
      final tags = e['tags'] as Map<String, dynamic>? ?? {};
      final name =
          (tags['name'] ??
                  tags['name:en'] ??
                  tags['name:ar'] ??
                  'Unnamed Mosque')
              .toString();
      final nameAr = tags['name:ar']?.toString();

      final rawLat = e['lat'] ?? e['center']?['lat'] ?? refLat;
      final rawLon = e['lon'] ?? e['center']?['lon'] ?? refLon;
      final lat = (rawLat as num).toDouble();
      final lon = (rawLon as num).toDouble();

      final addressParts = <String>[
        if (tags['addr:street'] != null) tags['addr:street'].toString(),
        if (tags['addr:city'] != null) tags['addr:city'].toString(),
        if (tags['addr:suburb'] != null) tags['addr:suburb'].toString(),
        if (tags['addr:quarter'] != null) tags['addr:quarter'].toString(),
      ];

      final sizeCategory = inferSizeCategory(
        buildingLevelsRaw: tags['building:levels'],
        capacityRaw: tags['capacity'],
        name: name,
        nameAr: nameAr,
      );
      final dist = haversineKm(refLat, refLon, lat, lon);

      return Mosque(
        id: e['id'].toString(),
        name: name,
        address: addressParts.isNotEmpty
            ? addressParts.join(', ')
            : 'Location coordinates: ${lat.toStringAsFixed(3)}, ${lon.toStringAsFixed(3)}',
        latitude: lat,
        longitude: lon,
        distanceKm: dist < 0.05 ? 0.1 : dist,
        isOpen: true,
        phoneNumber:
            tags['contact:phone']?.toString() ?? tags['phone']?.toString(),
        facilities: _buildFacilities(
          sizeCategory: sizeCategory,
          wheelchair: tags['wheelchair'] == 'yes',
          parking: tags['parking'] != null,
        ),
        nameAr: nameAr,
      );
    }).toList();
  }

  Mosque? _parseNominatimItem(
    Map<String, dynamic> item,
    double refLat,
    double refLon,
  ) {
    final extratags = item['extratags'] as Map<String, dynamic>? ?? {};
    final religion = extratags['religion']?.toString().toLowerCase();
    final building = extratags['building']?.toString().toLowerCase();

    if (religion != null && religion != 'muslim' && religion != 'islam') {
      return null;
    }

    final namedetails = item['namedetails'] as Map<String, dynamic>? ?? {};
    final rawName = item['name']?.toString().trim() ?? '';
    final nameAr = namedetails['name:ar']?.toString().trim();
    final nameEn = namedetails['name:en']?.toString().trim();
    final displayName = item['display_name']?.toString() ?? '';

    if (religion == null &&
        building != 'mosque' &&
        _hasNonMuslimKeyword('$rawName $nameAr $nameEn $displayName')) {
      return null;
    }

    final lat = double.tryParse(item['lat']?.toString() ?? '');
    final lon = double.tryParse(item['lon']?.toString() ?? '');
    if (lat == null || lon == null) return null;

    final name = rawName.isNotEmpty
        ? rawName
        : (nameEn != null && nameEn.isNotEmpty
              ? nameEn
              : (nameAr != null && nameAr.isNotEmpty
                    ? nameAr
                    : 'Unnamed Mosque'));

    final addrMap = item['address'] as Map<String, dynamic>? ?? {};
    final addressParts = <String>[
      if (addrMap['road'] != null) addrMap['road'].toString(),
      if (addrMap['neighbourhood'] != null)
        addrMap['neighbourhood'].toString()
      else if (addrMap['suburb'] != null)
        addrMap['suburb'].toString(),
      if (addrMap['city'] != null)
        addrMap['city'].toString()
      else if (addrMap['town'] != null)
        addrMap['town'].toString()
      else if (addrMap['state'] != null)
        addrMap['state'].toString(),
    ];

    final address = addressParts.isNotEmpty
        ? addressParts.join(', ')
        : (displayName.isNotEmpty
              ? displayName.split(',').take(3).join(', ').trim()
              : 'Location: ${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}');

    final sizeCategory = inferSizeCategory(
      buildingLevelsRaw: extratags['building:levels'],
      capacityRaw: extratags['capacity'],
      name: name,
      nameAr: nameAr,
    );
    final dist = haversineKm(refLat, refLon, lat, lon);

    return Mosque(
      id: (item['osm_id'] ?? item['place_id'] ?? '$lat,$lon').toString(),
      name: name,
      address: address,
      latitude: lat,
      longitude: lon,
      distanceKm: dist < 0.05 ? 0.1 : dist,
      isOpen: true,
      phoneNumber:
          extratags['contact:phone']?.toString() ??
          extratags['phone']?.toString(),
      facilities: _buildFacilities(
        sizeCategory: sizeCategory,
        wheelchair: extratags['wheelchair'] == 'yes',
        parking: extratags['parking'] != null,
      ),
      nameAr: (nameAr != null && nameAr.isNotEmpty)
          ? nameAr
          : (_containsArabic(name) ? name : null),
    );
  }

  Mosque? _parsePhotonFeature(
    Map<String, dynamic> feature,
    double refLat,
    double refLon,
  ) {
    final geometry = feature['geometry'] as Map<String, dynamic>?;
    final coords = geometry?['coordinates'] as List<dynamic>?;
    if (coords == null || coords.length < 2) return null;

    final lon = (coords[0] as num?)?.toDouble();
    final lat = (coords[1] as num?)?.toDouble();
    if (lat == null || lon == null) return null;

    final props = feature['properties'] as Map<String, dynamic>? ?? {};
    final rawName = props['name']?.toString().trim() ?? '';
    final name = rawName.isNotEmpty ? rawName : 'Unnamed Mosque';
    if (_hasNonMuslimKeyword('$name ${props['street'] ?? ''}')) {
      return null;
    }

    final addressParts = <String>[
      if (props['street'] != null) props['street'].toString(),
      if (props['locality'] != null)
        props['locality'].toString()
      else if (props['district'] != null)
        props['district'].toString(),
      if (props['city'] != null) props['city'].toString(),
    ];
    final address = addressParts.isNotEmpty
        ? addressParts.join(', ')
        : 'Location: ${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}';

    final sizeCategory = inferSizeCategory(name: name);
    final dist = haversineKm(refLat, refLon, lat, lon);

    return Mosque(
      id: (props['osm_id'] ?? '$lat,$lon').toString(),
      name: name,
      address: address,
      latitude: lat,
      longitude: lon,
      distanceKm: dist < 0.05 ? 0.1 : dist,
      isOpen: true,
      facilities: ['Size: $sizeCategory'],
      nameAr: _containsArabic(name) ? name : null,
    );
  }

  // ── Shared Geo & Parsing Helpers ────────────────────────────────────────────

  ({double minLat, double maxLat, double minLon, double maxLon}) _boundingBox(
    double latitude,
    double longitude,
    double radiusKm,
  ) {
    final latDelta = radiusKm / 111.0;
    final cosLat = math.cos(latitude * math.pi / 180.0).abs().clamp(0.2, 1.0);
    final lonDelta = radiusKm / (111.0 * cosLat);
    return (
      minLat: latitude - latDelta,
      maxLat: latitude + latDelta,
      minLon: longitude - lonDelta,
      maxLon: longitude + lonDelta,
    );
  }

  List<String> _buildFacilities({
    required String sizeCategory,
    required bool wheelchair,
    required bool parking,
  }) => [
    if (wheelchair) 'Wheelchair Access',
    if (parking) 'Parking',
    'Size: $sizeCategory',
  ];

  bool _hasNonMuslimKeyword(String raw) {
    final lower = raw.toLowerCase();
    return _nonMuslimKeywords.any(lower.contains);
  }

  bool _containsArabic(String text) => _arabicRegex.hasMatch(text);

  Map<String, dynamic>? _decodeJsonMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is String && raw.trimLeft().startsWith('{')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return null;
  }

  List<dynamic>? _decodeJsonList(dynamic raw) {
    if (raw is List<dynamic>) return raw;
    if (raw is String && raw.trimLeft().startsWith('[')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List<dynamic>) return decoded;
      } catch (_) {}
    }
    return null;
  }

  /// Removes duplicate OSM IDs and pins within 25m of each other, sorted nearest first.
  List<Mosque> _dedupeAndSort(List<Mosque> input) {
    final seenIds = <String>{};
    final unique = <Mosque>[];

    for (final m in input) {
      if (!seenIds.add(m.id)) continue;
      final isDuplicateCoord = unique.any(
        (u) =>
            haversineKm(u.latitude, u.longitude, m.latitude, m.longitude) <
            0.025,
      );
      if (isDuplicateCoord) continue;
      unique.add(m);
    }

    unique.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return unique;
  }

  Mosque _knownMosqueToEntity(Map<String, dynamic> m, double distanceKm) {
    final sizeCategory = inferSizeCategory(
      buildingLevelsRaw: m['building_levels'],
      name: m['name'] as String,
      nameAr: m['name_ar'] as String?,
    );
    return Mosque(
      id: m['id'] as String,
      name: m['name'] as String,
      address: m['address'] as String,
      latitude: m['latitude'] as double,
      longitude: m['longitude'] as double,
      distanceKm: distanceKm,
      isOpen: true,
      facilities: ['Size: $sizeCategory'],
      nameAr: m['name_ar'] as String?,
    );
  }

  List<Mosque> _getKnownMosquesNearBy(double lat, double lon) {
    final allWithDist =
        knownMosquesEgypt
            .map(
              (m) => _knownMosqueToEntity(
                m,
                haversineKm(
                  lat,
                  lon,
                  m['latitude'] as double,
                  m['longitude'] as double,
                ),
              ),
            )
            .toList()
          ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    final nearby = allWithDist.where((m) => m.distanceKm <= 200).toList();
    return nearby.isNotEmpty ? nearby : allWithDist.take(8).toList();
  }
}
