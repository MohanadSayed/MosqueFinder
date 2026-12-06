import 'dart:convert';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

class MosqueService {
  final Dio _dio;

  MosqueService(this._dio);

  // Known Egyptian mosques for immediate display while the API loads
  static const List<Map<String, dynamic>> _knownMosquesEgypt = [
    {
      'id': 'known_1',
      'name': 'Al-Azhar Mosque',
      'name_ar': 'الجامع الأزهر',
      'address': 'Al-Azhar Street, Islamic Cairo, Cairo',
      'latitude': 30.0457,
      'longitude': 31.2627,
      'building_levels': 3,
    },
    {
      'id': 'known_2',
      'name': 'Mosque of Muhammad Ali',
      'name_ar': 'مسجد محمد علي',
      'address': 'Citadel of Saladin, Cairo',
      'latitude': 30.0287,
      'longitude': 31.2599,
      'building_levels': 3,
    },
    {
      'id': 'known_3',
      'name': 'Sultan Hassan Mosque',
      'name_ar': 'مسجد ومدرسة السلطان حسن',
      'address': 'Citadel Square, Cairo',
      'latitude': 30.0322,
      'longitude': 31.2561,
      'building_levels': 3,
    },
    {
      'id': 'known_4',
      'name': 'Al-Hussein Mosque',
      'name_ar': 'مسجد الإمام الحسين',
      'address': 'Al-Hussein Square, Cairo',
      'latitude': 30.0478,
      'longitude': 31.2626,
      'building_levels': 2,
    },
    {
      'id': 'known_5',
      'name': 'Amr ibn al-As Mosque',
      'name_ar': 'جامع عمرو بن العاص',
      'address': 'Old Cairo (Fustat)',
      'latitude': 30.0101,
      'longitude': 31.2331,
      'building_levels': 3,
    },
    {
      'id': 'known_6',
      'name': 'Sayyida Zainab Mosque',
      'name_ar': 'مسجد السيدة زينب',
      'address': 'Sayyida Zainab Square, Cairo',
      'latitude': 30.0305,
      'longitude': 31.2384,
      'building_levels': 2,
    },
    {
      'id': 'known_7',
      'name': 'Abu al-Abbas al-Mursi Mosque',
      'name_ar': 'جامع المرسي أبو العباس',
      'address': 'Anfoushi, Alexandria',
      'latitude': 31.2057,
      'longitude': 29.8822,
      'building_levels': 3,
    },
    {
      'id': 'known_8',
      'name': 'Al-Qaed Ibrahim Mosque',
      'name_ar': 'جامع القائد إبراهيم',
      'address': 'Raml Station, Alexandria',
      'latitude': 31.2003,
      'longitude': 29.9016,
      'building_levels': 2,
    },
    {
      'id': 'known_9',
      'name': 'Sidi Ibrahim El Desouki Mosque',
      'name_ar': 'مسجد سيدي إبراهيم الدسوقي',
      'address': 'Desouk, Kafr El Sheikh',
      'latitude': 31.1278,
      'longitude': 30.6477,
      'building_levels': 3,
    },
    {
      'id': 'known_10',
      'name': 'Sidi Ahmed El Badawi Mosque',
      'name_ar': 'مسجد سيدي أحمد البدوي',
      'address': 'Tanta, Gharbia',
      'latitude': 30.7834,
      'longitude': 31.0003,
      'building_levels': 3,
    },
    {
      'id': 'known_11',
      'name': 'Al-Tabia Mosque',
      'name_ar': 'مسجد الطابية',
      'address': 'Aswan',
      'latitude': 24.0855,
      'longitude': 32.8988,
      'building_levels': 2,
    },
    {
      'id': 'known_12',
      'name': 'Al-Sahaba Mosque',
      'name_ar': 'مسجد الصحابة',
      'address': 'Old Market, Sharm El Sheikh',
      'latitude': 27.8631,
      'longitude': 34.2959,
      'building_levels': 3,
    },
    {
      'id': 'known_13',
      'name': 'Al-Mina Mosque',
      'name_ar': 'مسجد الميناء الكبير',
      'address': 'Hurghada Marina, Hurghada',
      'latitude': 27.2274,
      'longitude': 33.8421,
      'building_levels': 3,
    },
    {
      'id': 'known_14',
      'name': 'Local Neighborhood Mosque',
      'name_ar': 'مسجد التوبة',
      'address': 'Neighborhood, Cairo',
      'latitude': 30.0600,
      'longitude': 31.2200,
      'building_levels': 1,
    },
    {
      'id': 'known_15',
      'name': 'Small Community Prayer Hall',
      'name_ar': 'مصلّى الهداية',
      'address': 'Downtown, Giza',
      'latitude': 30.0100,
      'longitude': 31.2100,
      'building_levels': 1,
    },
  ];

  /// Infers mosque size category from OSM metadata or mosque name cues.
  static String inferSizeCategory({
    Object? buildingLevelsRaw,
    Object? capacityRaw,
    required String name,
    String? nameAr,
  }) {
    final parsedLevels = int.tryParse(buildingLevelsRaw?.toString() ?? '');
    if (parsedLevels != null) {
      if (parsedLevels > 2) return 'Large';
      if (parsedLevels == 2) return 'Medium';
      return 'Small';
    }

    final parsedCapacity = int.tryParse(capacityRaw?.toString() ?? '');
    if (parsedCapacity != null) {
      if (parsedCapacity >= 500) return 'Large';
      if (parsedCapacity >= 150) return 'Medium';
      return 'Small';
    }

    final combined = '${name.toLowerCase()} ${(nameAr ?? '').toLowerCase()}';
    if (combined.contains('زاوية') ||
        combined.contains('مصلى') ||
        combined.contains('مصلّى') ||
        combined.contains('prayer room') ||
        combined.contains('prayer hall') ||
        combined.contains('musalla') ||
        combined.contains('zawiya')) {
      return 'Small';
    }
    if (combined.contains('الجامع الكبير') ||
        combined.contains('المسجد الكبير') ||
        combined.contains('الأزهر') ||
        combined.contains('المركز الإسلامي') ||
        combined.contains('grand mosque') ||
        combined.contains('islamic center')) {
      return 'Large';
    }
    return 'Medium';
  }

  /// Computes great-circle distance in kilometers between two coordinates.
  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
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

  /// Get all famous mosques without geographic filtering
  List<Mosque> getFamousMosques() {
    return _knownMosquesEgypt.map((m) {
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
        distanceKm: 0, // Distance unknown until user location is set
        isOpen: true,
        facilities: ['Size: $sizeCategory'],
        nameAr: m['name_ar'] as String?,
      );
    }).toList();
  }

  static const List<String> _overpassEndpoints = [
    AppConstants.overpassUrl,
    'https://overpass.private.coffee/api/interpreter',
  ];

  static const String _photonUrl = 'https://photon.komoot.io/api/';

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

  Map<String, String> _osmHeaders() => {
    if (!kIsWeb) 'User-Agent': 'MosqueFinderApp/1.0',
    'Accept': 'application/json',
  };

  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 10.0,
  }) async {
    final effectiveRadiusKm = radiusKm.clamp(1.0, 25.0);

    // 1. Try Overpass API (fast timeout so we fall back quickly when overloaded)
    final overpassResults = await _fetchFromOverpass(
      latitude: latitude,
      longitude: longitude,
      radiusKm: effectiveRadiusKm,
    );
    if (overpassResults.isNotEmpty) {
      return _dedupeAndSort(overpassResults, latitude, longitude);
    }

    // 2. Fallback to Nominatim bounded search (very reliable when Overpass is 502/504)
    final nominatimResults = await _fetchFromNominatim(
      latitude: latitude,
      longitude: longitude,
      radiusKm: effectiveRadiusKm,
    );
    if (nominatimResults.isNotEmpty) {
      return _dedupeAndSort(nominatimResults, latitude, longitude);
    }

    // 3. Fallback to Photon OpenStreetMap search
    final photonResults = await _fetchFromPhoton(
      latitude: latitude,
      longitude: longitude,
      radiusKm: effectiveRadiusKm,
    );
    if (photonResults.isNotEmpty) {
      return _dedupeAndSort(photonResults, latitude, longitude);
    }

    // 4. Offline fallback to curated Egyptian mosques
    return _getKnownMosquesNearBy(latitude, longitude);
  }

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

    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await _dio.post(
          endpoint,
          data: {'data': query},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            headers: _osmHeaders(),
            receiveTimeout: const Duration(seconds: 6),
            sendTimeout: const Duration(seconds: 4),
          ),
        ).timeout(const Duration(seconds: 8));

        if (response.statusCode == 200 && response.data != null) {
          final data = _decodeJsonMap(response.data);
          final elements = data?['elements'] as List<dynamic>? ?? [];
          if (elements.isNotEmpty) {
            return _parseMosques(elements, latitude, longitude);
          }
        }
      } catch (_) {
        // Try next Overpass mirror or fall back to Nominatim/Photon
      }
    }

    return [];
  }

  Future<List<Mosque>> _fetchFromNominatim({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    final results = <Mosque>[];

    // Query a tight neighborhood box first so immediate mosques aren't crowded out
    // by Nominatim's 50-item limit.
    final tightRadius = math.min(radiusKm, 3.5);
    results.addAll(
      await _queryNominatimBox(
        latitude: latitude,
        longitude: longitude,
        boxRadiusKm: tightRadius,
      ),
    );

    if (radiusKm > 3.5 && results.length < 20) {
      final wideResults = await _queryNominatimBox(
        latitude: latitude,
        longitude: longitude,
        boxRadiusKm: radiusKm,
      );
      results.addAll(wideResults);
    }

    return results
        .where((m) => m.distanceKm <= radiusKm + 1.0)
        .toList();
  }

  Future<List<Mosque>> _queryNominatimBox({
    required double latitude,
    required double longitude,
    required double boxRadiusKm,
  }) async {
    final latDelta = boxRadiusKm / 111.0;
    final cosLat = math.cos(latitude * math.pi / 180.0).abs().clamp(0.2, 1.0);
    final lonDelta = boxRadiusKm / (111.0 * cosLat);

    final minLat = latitude - latDelta;
    final maxLat = latitude + latDelta;
    final minLon = longitude - lonDelta;
    final maxLon = longitude + lonDelta;
    final viewbox = '$minLon,$maxLat,$maxLon,$minLat';

    try {
      final response = await _dio.get(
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
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.data != null) {
        final list = _decodeJsonList(response.data);
        if (list == null) return [];

        final mosques = <Mosque>[];
        for (final raw in list) {
          if (raw is! Map<String, dynamic>) continue;
          final parsed = _parseNominatimItem(raw, latitude, longitude);
          if (parsed != null) mosques.add(parsed);
        }
        return mosques;
      }
    } catch (_) {
      // Fall through to Photon
    }

    return [];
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

    if (religion == null && building != 'mosque') {
      final checkText = '$rawName $nameAr $nameEn $displayName'.toLowerCase();
      for (final kw in _nonMuslimKeywords) {
        if (checkText.contains(kw)) return null;
      }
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

    final dist = _haversineKm(refLat, refLon, lat, lon);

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
      facilities: [
        if (extratags['wheelchair'] == 'yes') 'Wheelchair Access',
        if (extratags['parking'] != null) 'Parking',
        'Size: $sizeCategory',
      ],
      nameAr: (nameAr != null && nameAr.isNotEmpty)
          ? nameAr
          : (_containsArabic(name) ? name : null),
    );
  }

  Future<List<Mosque>> _fetchFromPhoton({
    required double latitude,
    required double longitude,
    required double radiusKm,
  }) async {
    final latDelta = radiusKm / 111.0;
    final cosLat = math.cos(latitude * math.pi / 180.0).abs().clamp(0.2, 1.0);
    final lonDelta = radiusKm / (111.0 * cosLat);
    final bbox =
        '${longitude - lonDelta},${latitude - latDelta},${longitude + lonDelta},${latitude + latDelta}';

    final collected = <Mosque>[];
    for (final q in const ['مسجد', 'mosque']) {
      try {
        final response = await _dio.get(
          _photonUrl,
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
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200 && response.data != null) {
          final data = _decodeJsonMap(response.data);
          final features = data?['features'] as List<dynamic>? ?? [];
          for (final f in features) {
            if (f is! Map<String, dynamic>) continue;
            final parsed = _parsePhotonFeature(f, latitude, longitude);
            if (parsed != null && parsed.distanceKm <= radiusKm + 1.0) {
              collected.add(parsed);
            }
          }
        }
      } catch (_) {
        // Continue to next query
      }
    }

    return collected;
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
    final name = props['name']?.toString().trim() ?? 'Unnamed Mosque';
    final checkText = '$name ${props['street'] ?? ''}'.toLowerCase();
    for (final kw in _nonMuslimKeywords) {
      if (checkText.contains(kw)) return null;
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

    final sizeCategory = inferSizeCategory(
      name: name.isNotEmpty ? name : 'Unnamed Mosque',
    );
    final dist = _haversineKm(refLat, refLon, lat, lon);

    return Mosque(
      id: (props['osm_id'] ?? '$lat,$lon').toString(),
      name: name.isNotEmpty ? name : 'Unnamed Mosque',
      address: address,
      latitude: lat,
      longitude: lon,
      distanceKm: dist < 0.05 ? 0.1 : dist,
      isOpen: true,
      facilities: ['Size: $sizeCategory'],
      nameAr: _containsArabic(name) ? name : null,
    );
  }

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

  bool _containsArabic(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) =>
      haversineKm(lat1, lon1, lat2, lon2);

  List<Mosque> _dedupeAndSort(
    List<Mosque> input,
    double refLat,
    double refLon,
  ) {
    final seenIds = <String>{};
    final unique = <Mosque>[];

    for (final m in input) {
      if (!seenIds.add(m.id)) continue;
      // Also avoid overlapping pins within ~25m from different OSM objects
      final isDuplicateCoord = unique.any(
        (u) => _haversineKm(u.latitude, u.longitude, m.latitude, m.longitude) < 0.025,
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

  // Filter known mosques to those near the query location
  List<Mosque> _getKnownMosquesNearBy(double lat, double lon) {
    final allWithDist = _knownMosquesEgypt.map((m) {
      final mLat = m['latitude'] as double;
      final mLon = m['longitude'] as double;
      final dist = _haversineKm(lat, lon, mLat, mLon);
      return _knownMosqueToEntity(m, dist);
    }).toList()..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    final nearby = allWithDist.where((m) => m.distanceKm <= 200).toList();
    return nearby.isNotEmpty ? nearby : allWithDist.take(8).toList();
  }

  Future<List<Mosque>> searchMosques(
    String query, {
    double? lat,
    double? lon,
  }) async {
    final refLat = lat ?? 30.0444;
    final refLon = lon ?? 31.2357;

    if (query.trim().isEmpty) {
      return getNearbyMosques(latitude: refLat, longitude: refLon);
    }

    final lower = query.trim().toLowerCase();
    final localMatches = _knownMosquesEgypt.where((m) {
      final n = (m['name'] as String).toLowerCase();
      final na = (m['name_ar'] as String? ?? '').toLowerCase();
      final addr = (m['address'] as String).toLowerCase();
      return n.contains(lower) || na.contains(lower) || addr.contains(lower);
    }).map((m) {
      final mLat = m['latitude'] as double;
      final mLon = m['longitude'] as double;
      final dist = _haversineKm(refLat, refLon, mLat, mLon);
      return _knownMosqueToEntity(m, dist);
    }).toList();

    // Try live search near user/map center first (Nominatim + Photon fallback)
    final liveMatches = await _searchLiveMosques(query.trim(), refLat, refLon);
    if (liveMatches.isNotEmpty || localMatches.isNotEmpty) {
      return _dedupeAndSort([...liveMatches, ...localMatches], refLat, refLon);
    }

    return [];
  }

  Future<List<Mosque>> _searchLiveMosques(
    String query,
    double refLat,
    double refLon,
  ) async {
    try {
      final response = await _dio.get(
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
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.data != null) {
        final list = _decodeJsonList(response.data);
        if (list != null) {
          final mosques = <Mosque>[];
          for (final raw in list) {
            if (raw is! Map<String, dynamic>) continue;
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
      final response = await _dio.get(
        _photonUrl,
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
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 && response.data != null) {
        final data = _decodeJsonMap(response.data);
        final features = data?['features'] as List<dynamic>? ?? [];
        final mosques = <Mosque>[];
        for (final f in features) {
          if (f is! Map<String, dynamic>) continue;
          final parsed = _parsePhotonFeature(f, refLat, refLon);
          if (parsed != null) mosques.add(parsed);
        }
        return mosques;
      }
    } catch (_) {}

    return _searchByOverpassNear(query, refLat, refLon);
  }

  Future<List<Mosque>> _searchByOverpassNear(
    String query,
    double lat,
    double lon,
  ) async {
    final escapedQuery = query.replaceAll('"', r'\"');
    final query2 =
        '''
[out:json][timeout:6];
(
  nwr["amenity"="place_of_worship"]["name"(~"$escapedQuery",i)](around:20000,$lat,$lon);
);
out center 50;
''';

    for (final endpoint in _overpassEndpoints) {
      try {
        final response = await _dio.post(
          endpoint,
          data: {'data': query2},
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            headers: _osmHeaders(),
            receiveTimeout: const Duration(seconds: 6),
            sendTimeout: const Duration(seconds: 4),
          ),
        ).timeout(const Duration(seconds: 8));

        if (response.statusCode == 200 && response.data != null) {
          final data = _decodeJsonMap(response.data);
          final elements = data?['elements'] as List<dynamic>? ?? [];
          if (elements.isNotEmpty) {
            return _parseMosques(elements, lat, lon);
          }
        }
      } catch (_) {}
    }
    return [];
  }

  List<Mosque> _parseMosques(
    List<dynamic> elements,
    double refLat,
    double refLon,
  ) {
    return elements.map((e) {
      final tags = e['tags'] as Map<String, dynamic>? ?? {};
      final name =
          tags['name'] ??
          tags['name:en'] ??
          tags['name:ar'] ??
          'Unnamed Mosque';
      final nameAr = tags['name:ar'];

      final rawLat = e['lat'] ?? e['center']?['lat'] ?? refLat;
      final rawLon = e['lon'] ?? e['center']?['lon'] ?? refLon;
      final lat = (rawLat as num).toDouble();
      final lon = (rawLon as num).toDouble();

      final addressParts = <String>[];
      if (tags['addr:street'] != null) addressParts.add(tags['addr:street']);
      if (tags['addr:city'] != null) addressParts.add(tags['addr:city']);
      if (tags['addr:suburb'] != null) addressParts.add(tags['addr:suburb']);
      if (tags['addr:quarter'] != null) addressParts.add(tags['addr:quarter']);
      final address = addressParts.isNotEmpty
          ? addressParts.join(', ')
          : 'Location coordinates: ${lat.toStringAsFixed(3)}, ${lon.toStringAsFixed(3)}';

      final sizeCategory = inferSizeCategory(
        buildingLevelsRaw: tags['building:levels'],
        capacityRaw: tags['capacity'],
        name: name.toString(),
        nameAr: nameAr?.toString(),
      );

      final dist = _haversineKm(refLat, refLon, lat, lon);

      return Mosque(
        id: e['id'].toString(),
        name: name,
        address: address,
        latitude: lat,
        longitude: lon,
        distanceKm: dist < 0.05 ? 0.1 : dist,
        isOpen: true,
        phoneNumber: tags['contact:phone'] ?? tags['phone'],
        facilities: [
          if (tags['wheelchair'] == 'yes') 'Wheelchair Access',
          if (tags['parking'] != null) 'Parking',
          'Size: $sizeCategory',
        ],
        nameAr: nameAr,
      );
    }).toList();
  }
}
