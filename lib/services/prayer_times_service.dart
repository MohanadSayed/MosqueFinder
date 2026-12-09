import 'dart:math';
import 'package:dio/dio.dart';
import 'package:mosquefinder_app/domain/entities/prayer_times.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Client for fetching daily prayer times from the AlAdhan API and computing Qibla.
class PrayerTimesService {
  final Dio _dio;

  PrayerTimesService(this._dio);

  /// Fetches daily prayer timings for ([latitude], [longitude]).
  Future<PrayerTimes> getPrayerTimes({
    required double latitude,
    required double longitude,
    DateTime? date,
    int method = AppConstants.alAdhanCalculationMethod,
  }) async {
    final targetDate = date ?? DateTime.now();
    final formattedDate =
        '${targetDate.day.toString().padLeft(2, '0')}-'
        '${targetDate.month.toString().padLeft(2, '0')}-'
        '${targetDate.year}';

    final response = await _dio.get(
      '${AppConstants.alAdhanBaseUrl}/timings/$formattedDate',
      queryParameters: {
        'latitude': latitude,
        'longitude': longitude,
        'method': method,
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
        qiblaDirection: _calculateQibla(latitude, longitude),
        methodName: _methodName(method),
        locationName: 'Egypt',
      );
    }

    throw Exception('Failed to fetch prayer times');
  }

  /// Reverse-geocodes ([latitude], [longitude]) into a city/town label via Nominatim.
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
        return (address['city'] ??
                address['town'] ??
                address['village'] ??
                address['county'] ??
                'Unknown Location')
            .toString();
      }
    } catch (_) {
      // Return fallback label if reverse geocoding is unavailable
    }
    return 'Unknown Location';
  }

  static String _methodName(int method) {
    switch (method) {
      case 3:
        return 'Muslim World League';
      case 4:
        return 'Umm al-Qura';
      case 5:
      default:
        return 'Egyptian General Authority';
    }
  }

  /// Spherical trigonometry bearing in degrees clockwise from true north toward Makkah.
  double _calculateQibla(double lat, double lon) {
    const meccaLat = 21.4225;
    const meccaLon = 39.8262;
    final lat1 = lat * pi / 180;
    final lat2 = meccaLat * pi / 180;
    final dLon = (meccaLon - lon) * pi / 180;

    final y = sin(dLon);
    final x = cos(lat1) * tan(lat2) - sin(lat1) * cos(dLon);
    final angle = atan2(y, x) * 180 / pi;
    return (angle + 360) % 360;
  }
}
