import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosquefinder_app/core/utils/map_launcher.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  group('MapLauncher tests', () {
    testWidgets(
      'openDirections falls back through candidates when earlier schemes fail',
      (tester) async {
        final attempted = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => MapLauncher.openDirections(
                    context,
                    latitude: 24.0855,
                    longitude: 32.8988,
                    mosqueName: 'Al-Tabia Mosque',
                    launcher: (uri, {mode = LaunchMode.platformDefault}) async {
                      attempted.add('${uri.scheme}:$mode');
                      // Fail google.navigation and geo, succeed on Google Maps HTTPS
                      return uri.scheme == 'https';
                    },
                  ),
                  child: const Text('Go'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Go'));
        await tester.pumpAndSettle();

        expect(attempted, [
          'google.navigation:${LaunchMode.externalApplication}',
          'geo:${LaunchMode.externalApplication}',
          'https:${LaunchMode.externalApplication}',
        ]);
        expect(find.text('Could not open navigation app'), findsNothing);
      },
    );

    testWidgets(
      'openOsmMap falls back to inAppBrowserView and geo when external browser fails',
      (tester) async {
        final attempted = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => MapLauncher.openOsmMap(
                    context,
                    latitude: 24.0855,
                    longitude: 32.8988,
                    mosqueName: 'Al-Tabia Mosque',
                    launcher: (uri, {mode = LaunchMode.platformDefault}) async {
                      attempted.add('${uri.scheme}:$mode');
                      return mode == LaunchMode.inAppBrowserView;
                    },
                  ),
                  child: const Text('OSM'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('OSM'));
        await tester.pumpAndSettle();

        expect(attempted, [
          'https:${LaunchMode.externalApplication}',
          'https:${LaunchMode.inAppBrowserView}',
        ]);
        expect(find.text('Could not open OpenStreetMap'), findsNothing);
      },
    );

    testWidgets('openDirections shows snackbar when all candidates fail', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => MapLauncher.openDirections(
                  context,
                  latitude: 24.0855,
                  longitude: 32.8988,
                  mosqueName: 'Al-Tabia Mosque',
                  launcher: (uri, {mode = LaunchMode.platformDefault}) async =>
                      false,
                ),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      expect(find.text('Could not open navigation app'), findsOneWidget);
    });
  });
}
