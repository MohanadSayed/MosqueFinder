import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/services/mosque_service.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'mocks/mock_favorites_repository.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubHttpClientAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  group('MosqueService nearby fallback tests', () {
    test(
      'falls back to Nominatim when Overpass returns 502 or HTML error, filtering out non-Muslim places',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
          final url = options.uri.toString();
          if (url.contains('overpass-api.de')) {
            return ResponseBody.fromString('502 Bad Gateway', 502);
          }
          if (url.contains('overpass.private.coffee')) {
            // Simulate Overpass returning HTTP 200 with an HTML runtime error
            return ResponseBody.fromString(
              '<html><title>OSM3S Response</title><p>Error: runtime error</p></html>',
              200,
              headers: {
                Headers.contentTypeHeader: ['text/html'],
              },
            );
          }
          if (url.contains('nominatim.openstreetmap.org')) {
            return _jsonResponse([
              {
                'osm_id': 547744252,
                'name': 'El-Madina',
                'lat': '29.9522707',
                'lon': '31.0903631',
                'display_name': 'El-Madina, شارع مدرسة الحسام, منطقة ع, الجيزة',
                'address': {
                  'road': 'شارع مدرسة الحسام',
                  'neighbourhood': 'منطقة ع',
                  'state': 'الجيزة',
                },
                'extratags': {'religion': 'muslim', 'building': 'yes'},
                'namedetails': {'name': 'El-Madina'},
              },
              {
                'osm_id': 547713993,
                'name': 'Saint Mark',
                'lat': '29.9723225',
                'lon': '31.0911012',
                'display_name': 'Saint Mark, الجيزة',
                'extratags': {'religion': 'christian'},
                'namedetails': {'name': 'Saint Mark'},
              },
              {
                'osm_id': 5292044306,
                'name': 'El-Walid',
                'lat': '29.9555885',
                'lon': '31.0888935',
                'display_name': 'El-Walid, منطقة ع, الجيزة',
                'extratags': {'religion': 'muslim'},
                'namedetails': {'name': 'El-Walid'},
              },
            ]);
          }
          return ResponseBody.fromString('Not found', 404);
        });

        final service = MosqueService(dio);
        final mosques = await service.getNearbyMosques(
          latitude: 29.955,
          longitude: 31.089,
          radiusKm: 10,
        );

        expect(mosques.length, 2);
        expect(mosques.any((m) => m.name == 'Saint Mark'), isFalse);
        expect(mosques.first.name, 'El-Walid');
        expect(mosques.last.name, 'El-Madina');
        expect(mosques.first.distanceKm, lessThan(mosques.last.distanceKm));
      },
    );

    test('falls back to Photon when Overpass and Nominatim fail', () async {
      final dio = Dio();
      dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
        final url = options.uri.toString();
        if (url.contains('overpass') || url.contains('nominatim')) {
          return ResponseBody.fromString('Service Unavailable', 503);
        }
        if (url.contains('photon.komoot.io')) {
          return _jsonResponse({
            'type': 'FeatureCollection',
            'features': [
              {
                'type': 'Feature',
                'properties': {
                  'osm_id': 795026764,
                  'name': 'مسجد الحسين بن علي',
                  'street': 'شارع 48',
                  'city': 'الجيزة',
                },
                'geometry': {
                  'type': 'Point',
                  'coordinates': [31.1002497, 29.9541568],
                },
              },
            ],
          });
        }
        return ResponseBody.fromString('Not found', 404);
      });

      final service = MosqueService(dio);
      final mosques = await service.getNearbyMosques(
        latitude: 29.955,
        longitude: 31.089,
        radiusKm: 10,
      );

      expect(mosques.length, 1);
      expect(mosques.first.name, 'مسجد الحسين بن علي');
      expect(mosques.first.nameAr, 'مسجد الحسين بن علي');
      expect(mosques.first.distanceKm, lessThan(2.0));
    });
  });

  group('MosqueViewModel.relocateUser tests', () {
    test(
      'updates map center, clears previous error and selection, and loads nearby mosques',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
          if (options.uri.toString().contains('nominatim.openstreetmap.org')) {
            return _jsonResponse([
              {
                'osm_id': 5292044306,
                'name': 'El-Walid',
                'lat': '29.9555885',
                'lon': '31.0888935',
                'display_name': 'El-Walid, منطقة ع',
                'extratags': {'religion': 'muslim'},
                'namedetails': {'name': 'El-Walid'},
              },
            ]);
          }
          return ResponseBody.fromString('502', 502);
        });

        final service = MosqueService(dio);
        final vm = MosqueViewModel(service, MockFavoritesRepository());
        vm.selectMosque(
          const Mosque(
            id: 'old',
            name: 'Old Mosque',
            address: 'Cairo',
            latitude: 30.0444,
            longitude: 31.2357,
            distanceKm: 1.0,
            isOpen: true,
          ),
        );

        await vm.relocateUser(29.955, 31.089);

        expect(vm.mapCenterLat, 29.955);
        expect(vm.mapCenterLon, 31.089);
        expect(vm.selectedMosque, isNull);
        expect(vm.errorMessage, isNull);
        expect(vm.mosques.length, 1);
        expect(vm.mosques.first.name, 'El-Walid');
      },
    );
  });
}
