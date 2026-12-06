import 'package:flutter/material.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language / اللغة'),
            subtitle: const Text('English / العربية'),
            onTap: () {
              // Language change handler (supported via app locale state if lifted, simplified here)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Language selection available in app settings.',
                  ),
                ),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About Mosque Finder'),
            subtitle: const Text('Version 1.0.0+1'),
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'Mosque Finder',
                applicationVersion: '1.0.0',
                applicationLegalese: 'OpenStreetMap data contributors',
                children: [
                  const Text(
                    'Discover nearby mosques with real-time OpenStreetMap data, Qibla direction, and easy navigation.',
                  ),
                ],
              );
            },
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.privacy_tip_outlined),
            title: Text('Privacy & Data Source'),
            subtitle: Text(
              'Uses OpenStreetMap Overpass API. Location stays on device.',
            ),
          ),
        ],
      ),
    );
  }
}
