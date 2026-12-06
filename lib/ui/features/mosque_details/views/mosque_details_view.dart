import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mosquefinder_app/core/utils/map_launcher.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';
import '../../mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';

class MosqueDetailsView extends StatelessWidget {
  final Mosque mosque;
  final MosqueViewModel viewModel;

  const MosqueDetailsView({
    super.key,
    required this.mosque,
    required this.viewModel,
  });

  Future<void> _openNavigation(BuildContext context) {
    return MapLauncher.openDirections(
      context,
      latitude: mosque.latitude,
      longitude: mosque.longitude,
      mosqueName: mosque.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(mosque.name)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              height: 250,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(mosque.latitude, mosque.longitude),
                  initialZoom: 16,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(mosque.latitude, mosque.longitude),
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          mosque.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      ListenableBuilder(
                        listenable: viewModel,
                        builder: (context, _) => IconButton(
                          icon: Icon(
                            viewModel.isFavorite(mosque.id)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: Colors.red,
                            size: 32,
                          ),
                          onPressed: () => viewModel.toggleFavorite(mosque),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(mosque.address, style: const TextStyle(fontSize: 16)),
                  const SizedBox(height: 16),
                  Text('Facilities: ${mosque.facilities.join(', ')}'),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _openNavigation(context),
                      icon: const Icon(Icons.directions),
                      label: Text(l10n.directions),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
