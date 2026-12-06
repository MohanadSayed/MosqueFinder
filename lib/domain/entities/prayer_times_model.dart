class PrayerTimesResponse {
  final String date;
  final String fajr;
  final String sunrise;
  final String dhuhr;
  final String asr;
  final String maghrib;
  final String isha;
  final double qiblaDirection;
  final String methodName;
  final String locationName;

  const PrayerTimesResponse({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.qiblaDirection,
    required this.methodName,
    required this.locationName,
  });

  factory PrayerTimesResponse.fromJson(Map<String, dynamic> json) {
    final timings = json['data']['timings'] as Map<String, dynamic>;
    final meta = json['data']['meta'] as Map<String, dynamic>? ?? {};
    final method = meta['method'] as String? ?? 'Egyptian General Authority';

    return PrayerTimesResponse(
      date: json['data']['date']['gregorian']['date'] as String,
      fajr: timings['Fajr'] as String,
      sunrise: timings['Sunrise'] as String,
      dhuhr: timings['Dhuhr'] as String,
      asr: timings['Asr'] as String,
      maghrib: timings['Maghrib'] as String,
      isha: timings['Isha'] as String,
      qiblaDirection: 0,
      methodName: method,
      locationName: '',
    );
  }
}
