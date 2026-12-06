import 'dart:math';
import 'package:dio/dio.dart';
import 'package:mosquefinder_app/domain/entities/prayer_times.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

class PrayerTimesService {
  final Dio _dio;
  PrayerTimesService(this._dio);

  Future<PrayerTimes> getPrayerTimes({
    required double latitude,
    required double longitude,
    DateTime? date,
  }) async {
    final now = date ?? DateTime.now();
    final formattedDate =
        '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';

    final response = await _dio.get(
      '${AppConstants.alAdhanBaseUrl}/timings/$formattedDate',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'method': AppConstants.alAdhanCalculationMethod,
      },
    );

    if (response.statusCode == 200) {
      final data = response.data as Map<String, dynamic>;
      final timings = data['data']['timings'] as Map<String, dynamic>;

      return PrayerTimes(
        date: formattedDate,
        fajr: timings['Fajr'] as String,
        sunrise: timings['Sunrise'] as String,
        dhuhr: timings['Dhuhr'] as String,
        asr: timings['Asr'] as String,
        maghrib: timings['Maghrib'] as String,
        isha: timings['Isha'] as String,
        qiblaDirection: _getQibla(latitude, longitude),
        methodName: 'Egyptian General Authority',
        locationName: 'Egypt',
      );
    }

    throw Exception('Failed to fetch prayer times');
  }

  Future<String> getLocationName(double latitude, double longitude) async {
    try {
      final response = await _dio.get(
        '${AppConstants.nominatimUrl}/reverse',
        queryParameters: {
          'lat': latitude,
          'lon': longitude,
          'format': 'json',
          'zoom': '10',
        },
        options: Options(headers: {'User-Agent': 'MosqueFinder/1.0'}),
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>? ?? {};
        return address['city'] ??
            address['town'] ??
            address['village'] ??
            address['county'] ??
            'Unknown Location';
      }
    } catch (e) {
      // ignore
    }
    return 'Unknown Location';
  }

  double _getQibla(double lat, double lon) {
    // Approximate Qibla direction from coordinates to Mecca
    const meccaLat = 21.4225;
    const meccaLon = 39.8262;
    final lat1 = lat * 3.14159265 / 180;
    final lat2 = meccaLat * 3.14159265 / 180;
    final dLon = (meccaLon - lon) * 3.14159265 / 180;

    final y = sin(dLon);
    final x = cos(lat1) * tan(lat2) - sin(lat1) * cos(dLon);
    final angle = atan2(y, x) * 180 / 3.14159265;

    return (angle + 360) % 360;
  }
}
