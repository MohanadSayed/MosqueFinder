import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Injectable URL launcher callback for unit/widget testing.
typedef UrlLauncherFn = Future<bool> Function(Uri uri, {LaunchMode mode});

/// Launches external navigation or OpenStreetMap views with ordered fallbacks
/// for Android package-visibility rules and restricted browsers.
class MapLauncher {
  MapLauncher._();

  static Future<bool> _defaultLauncher(
    Uri uri, {
    LaunchMode mode = LaunchMode.platformDefault,
  }) => launchUrl(uri, mode: mode);

  /// Tries each `(uri, mode)` candidate sequentially until one succeeds.
  static Future<bool> launchFirstSupported(
    List<({Uri uri, LaunchMode mode})> candidates, {
    UrlLauncherFn? launcher,
  }) async {
    final launch = launcher ?? _defaultLauncher;
    for (final candidate in candidates) {
      try {
        if (await launch(candidate.uri, mode: candidate.mode)) {
          return true;
        }
      } catch (_) {
        // Ignore scheme errors and try the next fallback
      }
    }
    return false;
  }

  /// Opens turn-by-turn directions to [latitude],[longitude].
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
        uri: Uri.parse(
          'geo:$latitude,$longitude?q=$latitude,$longitude($encodedName)',
        ),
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

  /// Opens the mosque coordinates in OpenStreetMap or a native geo handler.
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
        uri: Uri.parse(
          'geo:$latitude,$longitude?q=$latitude,$longitude($encodedName)',
        ),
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
