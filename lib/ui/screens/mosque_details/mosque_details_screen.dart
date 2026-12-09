import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mosquefinder_app/core/utils/map_launcher.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Detailed mosque view with embedded OSM preview, facilities, and directions launcher.
class MosqueDetailsScreen extends StatelessWidget {
  final Mosque mosque;
  final MosqueViewModel viewModel;

  const MosqueDetailsScreen({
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

  Future<void> _openMapApp(BuildContext context) {
    return MapLauncher.openOsmMap(
      context,
      latitude: mosque.latitude,
      longitude: mosque.longitude,
      mosqueName: mosque.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          _buildSliverMapBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTitleAndSizeBadge(theme, isDark),
                  const SizedBox(height: 8),
                  _buildMetadataRows(theme),
                  const SizedBox(height: 16),
                  const Divider(),
                  _buildFacilitiesSection(theme, isDark),
                  const SizedBox(height: 16),
                  const Divider(),
                  _buildActionButtons(context, l10n),
                  const SizedBox(height: 24),
                  _buildSourceAttribution(theme, isDark),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverMapBar() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      flexibleSpace: FlexibleSpaceBar(
        background: FlutterMap(
          options: MapOptions(
            initialCenter: LatLng(mosque.latitude, mosque.longitude),
            initialZoom: 15,
          ),
          children: [
            TileLayer(
              urlTemplate: AppConstants.osmTileUrl,
              userAgentPackageName: AppConstants.userAgentPackageName,
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: LatLng(mosque.latitude, mosque.longitude),
                  child: const Icon(
                    Icons.mosque,
                    color: AppConstants.primary,
                    size: 36,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final isFav = viewModel.isFavorite(mosque.id);
            return IconButton(
              icon: Icon(
                isFav ? Icons.favorite : Icons.favorite_border,
                color: isFav ? Colors.red : Colors.white,
              ),
              onPressed: () => viewModel.toggleFavorite(mosque),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTitleAndSizeBadge(ThemeData theme, bool isDark) {
    final sizeCategory = mosque.sizeLabel;
    final isLarge = mosque.size == MosqueSize.large;

    return Row(
      children: [
        Expanded(
          child: Text(
            mosque.name,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isLarge
                ? Colors.deepOrange.withValues(alpha: 0.15)
                : AppConstants.primaryLight.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            sizeCategory,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isLarge
                  ? Colors.deepOrange
                  : (isDark ? AppConstants.darkPrimary : AppConstants.primary),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMetadataRows(ThemeData theme) {
    final secondaryText = theme.colorScheme.onSurface.withValues(alpha: 0.7);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.location_on,
              size: 18,
              color: AppConstants.textSecondary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                mosque.address,
                style: TextStyle(color: secondaryText, fontSize: 14),
              ),
            ),
          ],
        ),
        if (mosque.distanceKm > 0) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.directions,
                size: 18,
                color: AppConstants.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                '${mosque.distanceKm.toStringAsFixed(1)} km away',
                style: TextStyle(color: secondaryText, fontSize: 14),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildFacilitiesSection(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Facilities',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: mosque.facilities.map((facility) {
            return Chip(
              label: Text(facility, style: const TextStyle(fontSize: 12)),
              backgroundColor: AppConstants.primaryLight.withValues(
                alpha: isDark ? 0.22 : 0.3,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context, AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _openNavigation(context),
            icon: const Icon(Icons.directions),
            label: Text(l10n.directions),
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: () => _openMapApp(context),
          icon: const Icon(Icons.map),
          label: const Text('OSM Map'),
        ),
      ],
    );
  }

  Widget _buildSourceAttribution(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppConstants.primaryLight.withValues(alpha: isDark ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppConstants.primaryLight.withValues(alpha: isDark ? 0.4 : 1),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: isDark ? AppConstants.darkPrimary : AppConstants.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Data source: OpenStreetMap Overpass API. Use for informational purposes only.',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
