import 'package:equatable/equatable.dart';

/// Daily prayer timings and Qibla bearing for a given date and coordinate.
class PrayerTimes extends Equatable {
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

  const PrayerTimes({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.qiblaDirection,
    this.methodName = 'Egyptian General Authority',
    this.locationName = 'Cairo, Egypt',
  });

  @override
  List<Object?> get props => [
    date,
    fajr,
    sunrise,
    dhuhr,
    asr,
    maghrib,
    isha,
    qiblaDirection,
    methodName,
    locationName,
  ];

  /// Ordered map of prayer names to `HH:mm` formatted strings.
  Map<String, String> get timings => {
    'Fajr': fajr,
    'Sunrise': sunrise,
    'Dhuhr': dhuhr,
    'Asr': asr,
    'Maghrib': maghrib,
    'Isha': isha,
  };
}
