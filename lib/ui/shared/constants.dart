import 'dart:ui';

/// App-wide design tokens, map defaults, and external API configuration.
class AppConstants {
  AppConstants._();

  // Light mode palette
  static const Color primary = Color(0xFF2E7D32);
  static const Color primaryLight = Color(0xFFA5D6A7);
  static const Color secondary = Color(0xFF6B7280);
  static const Color background = Color(0xFFF8FAF8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);

  // Dark mode palette
  static const Color darkPrimary = Color(0xFF4CAF50);
  static const Color darkTextPrimary = Color(0xFFE8F5E9);
  static const Color darkTextSecondary = Color(0xFFA3B8AC);
  static const Color darkBackground = Color(0xFF111915);
  static const Color darkSurface = Color(0xFF1A2620);
  static const Color darkBorder = Color(0xFF273930);

  // Default map centers (Egypt overview and Cairo fallback)
  static const double egyptCenterLat = 26.8;
  static const double egyptCenterLon = 30.8;
  static const double egyptZoom = 6;
  static const double cairoLat = 30.0444;
  static const double cairoLon = 31.2357;

  // OpenStreetMap & external API endpoints
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackageName = 'com.mosquefinder.app';
  static const String overpassUrl = 'https://overpass-api.de/api/interpreter';
  static const String nominatimUrl = 'https://nominatim.openstreetmap.org';
  static const String photonUrl = 'https://photon.komoot.io/api/';
  static const String alAdhanBaseUrl = 'https://api.aladhan.com/v1';
  static const int alAdhanCalculationMethod = 5; // Egyptian General Authority

  // Spacing scale
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  // Corner radii
  static const double radiusSmall = 8;
  static const double radiusMedium = 12;
  static const double radiusLarge = 16;
  static const double radiusFull = 999;
}
