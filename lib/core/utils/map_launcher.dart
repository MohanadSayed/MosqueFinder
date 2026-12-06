import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

typedef UrlLauncherFn = Future<bool> Function(Uri uri, {LaunchMode mode});

/// Shared helper to launch external map/navigation apps with safe fallbacks
/// across Android 11+ package visibility and OEM browsers.
class MapLauncher {
  static Future<bool> _defaultLauncher(
    Uri uri, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) => launchUrl(uri, mode: mode);

  static Future<bool> launchFirstSupported(
    List<({Uri uri, LaunchMode mode})> candidates, {
    UrlLauncherFn? launcher,
  }) async {
    final launch = launcher ?? _defaultLauncher;
    for (final candidate in candidates) {
      try {
        final launched = await launch(candidate.uri, mode: candidate.mode);
        if (launched) return true;
      } catch (_) {
        // Try next candidate
      }
    }
    return false;
  }

  /// Opens turn-by-turn directions to [latitude],[longitude], trying native
  /// navigation/geo intents first and falling back to Google Maps web/in-app browser.
  static Future<bool> openDirections(
    BuildContext context, {
    required double latitude,
    required double longitude,
    required String mosqueName,
    UrlLauncherFn? launcher,
  }) async {
    final encodedName = Uri.encodeComponent(mosqueName);
    final googleMapsDir = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude',
    );
    final launched = await launchFirstSupported([
      (
        uri: Uri.parse('google.navigation:q=$latitude,$longitude&mode=d'),
        mode: LaunchMode.externalApplication,
      ),
      (
        uri: Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude($encodedName)'),
        mode: LaunchMode.externalApplication,
      ),
      (uri: googleMapsDir, mode: LaunchMode.externalApplication),
      (uri: googleMapsDir, mode: LaunchMode.inAppBrowserView),
    ], launcher: launcher);

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open navigation app')),
      );
    }
    return launched;
  }

  /// Opens the mosque location on OpenStreetMap, falling back to an in-app
  /// browser tab or native geo intent if no external browser handles it.
  static Future<bool> openOsmMap(
    BuildContext context, {
    required double latitude,
    required double longitude,
    required String mosqueName,
    UrlLauncherFn? launcher,
  }) async {
    final encodedName = Uri.encodeComponent(mosqueName);
    final osmUrl = Uri.parse(
      'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=17/$latitude/$longitude',
    );
    final launched = await launchFirstSupported([
      (uri: osmUrl, mode: LaunchMode.externalApplication),
      (uri: osmUrl, mode: LaunchMode.inAppBrowserView),
      (
        uri: Uri.parse('geo:$latitude,$longitude?q=$latitude,$longitude($encodedName)'),
        mode: LaunchMode.externalApplication,
      ),
    ], launcher: launcher);

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open OpenStreetMap')),
      );
    }
    return launched;
  }
}
