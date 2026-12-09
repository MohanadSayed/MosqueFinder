import 'package:flutter/material.dart';

/// Shared informational dialogs reused across Profile and Settings screens.
class AppInfoDialogs {
  AppInfoDialogs._();

  static void showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Mosque Finder',
      applicationVersion: '1.0.0',
      applicationLegalese: '© 2024 Mosque Finder\nOpenStreetMap contributors',
      children: const [
        SizedBox(height: 8),
        Text(
          'Discover nearby mosques with real-time OpenStreetMap data '
          'and accurate prayer times for Egypt.',
        ),
      ],
    );
  }

  static void showPrivacy(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Text(
            'Mosque Finder stores local preferences on your device and syncs '
            'your account profile and saved mosques securely when signed in.\n\n'
            'Your location is used only to find nearby mosques and is never '
            'shared with third parties.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  static void showDataSources(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Data Sources & Attribution'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('• Map Tiles: OpenStreetMap contributors'),
            SizedBox(height: 8),
            Text('• Mosque Data: OpenStreetMap Overpass API'),
            SizedBox(height: 8),
            Text('• Prayer Times: AlAdhan API'),
            SizedBox(height: 8),
            Text('• Calculation: Egyptian General Authority (Method 5)'),
            SizedBox(height: 8),
            Text('• Geocoding: OpenStreetMap Nominatim'),
            SizedBox(height: 16),
            Text(
              'All data is subject to respective terms of service. '
              'Use for informational purposes only.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
