import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:mosquefinder_app/domain/entities/prayer_times.dart';
import 'package:mosquefinder_app/services/prayer_times_service.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/loading_widget.dart';

/// Displays daily prayer timings fetched from AlAdhan API and highlights the next prayer.
class PrayerTimesScreen extends StatefulWidget {
  final double latitude;
  final double longitude;
  final String locationName;

  const PrayerTimesScreen({
    super.key,
    required this.latitude,
    required this.longitude,
    this.locationName = 'Cairo, Egypt',
  });

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  late final PrayerTimesService _service;
  PrayerTimes? _prayerTimes;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _service = PrayerTimesService(Dio());
    _fetchPrayerTimes();
  }

  Future<void> _fetchPrayerTimes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.getPrayerTimes(
        latitude: widget.latitude,
        longitude: widget.longitude,
      );
      if (!mounted) return;
      setState(() {
        _prayerTimes = result;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Failed to fetch prayer times. Please check your connection.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchPrayerTimes,
          ),
        ],
      ),
      body: _isLoading
          ? const LoadingWidget(message: 'Loading prayer times...')
          : _errorMessage != null
          ? AppErrorWidget(message: _errorMessage!, onRetry: _fetchPrayerTimes)
          : _prayerTimes == null
          ? const EmptyStateWidget(
              icon: Icons.schedule,
              title: 'No prayer times available',
            )
          : _buildContent(context, _prayerTimes!),
    );
  }

  Widget _buildContent(BuildContext context, PrayerTimes times) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    final prayerOrder = [
      ('Fajr', times.fajr),
      ('Sunrise', times.sunrise),
      ('Dhuhr', times.dhuhr),
      ('Asr', times.asr),
      ('Maghrib', times.maghrib),
      ('Isha', times.isha),
    ];
    final nextPrayer = _findNextPrayer(prayerOrder, now);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildLocationCard(now, nextPrayer),
          const SizedBox(height: 24),
          for (final (name, time) in prayerOrder)
            _buildPrayerRow(theme, isDark, name, time, name == nextPrayer),
          const SizedBox(height: 24),
          _buildMethodFooter(theme, isDark),
        ],
      ),
    );
  }

  String? _findNextPrayer(List<(String, String)> prayers, DateTime now) {
    final currentMinutes = now.hour * 60 + now.minute;
    for (final (name, time) in prayers) {
      final parts = time.split(':');
      if (parts.length != 2) continue;
      final h = int.tryParse(parts[0]) ?? 0;
      final m = int.tryParse(parts[1]) ?? 0;
      if (h * 60 + m > currentMinutes) return name;
    }
    return null;
  }

  Widget _buildLocationCard(DateTime now, String? nextPrayer) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Icon(Icons.location_on, color: Colors.white, size: 32),
          const SizedBox(height: 8),
          Text(
            widget.locationName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${now.day}/${now.month}/${now.year}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          if (nextPrayer != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    'Next: $nextPrayer',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrayerRow(
    ThemeData theme,
    bool isDark,
    String name,
    String time,
    bool isNext,
  ) {
    final activePrimary = isDark
        ? theme.colorScheme.primary
        : AppConstants.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isNext
            ? AppConstants.primary.withValues(alpha: isDark ? 0.22 : 0.1)
            : (theme.cardTheme.color ?? theme.colorScheme.surface),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isNext
              ? activePrimary
              : (isDark ? AppConstants.darkBorder : AppConstants.border),
          width: isNext ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                _getPrayerIcon(name),
                color: isNext
                    ? activePrimary
                    : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                  color: isNext ? activePrimary : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          Text(
            time,
            style: TextStyle(
              fontSize: 18,
              fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
              color: isNext ? activePrimary : theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMethodFooter(ThemeData theme, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppConstants.primary.withValues(alpha: isDark ? 0.15 : 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark
              ? AppConstants.darkBorder
              : AppConstants.primaryLight.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: isDark ? theme.colorScheme.primary : AppConstants.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Calculated using Egyptian General Authority method (Method 5)',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getPrayerIcon(String name) {
    switch (name) {
      case 'Fajr':
        return Icons.nightlight;
      case 'Sunrise':
        return Icons.wb_sunny;
      case 'Dhuhr':
        return Icons.light_mode;
      case 'Asr':
        return Icons.cloud;
      case 'Maghrib':
        return Icons.wb_sunny_outlined;
      case 'Isha':
        return Icons.nights_stay;
      default:
        return Icons.schedule;
    }
  }
}
