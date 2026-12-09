import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/widgets/map_controls.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/widgets/map_search_header.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/widgets/selected_mosque_card.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Interactive OpenStreetMap view showing mosque markers, search, filters, and GPS locate.
class MapScreen extends StatefulWidget {
  final MosqueViewModel viewModel;

  const MapScreen({super.key, required this.viewModel});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;
  bool _locationRequested = false;
  LatLng? _userLocation;

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {});
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 400), () {
      widget.viewModel.searchMosques(query);
    });
  }

  void _clearSearch() {
    _searchController.clear();
    widget.viewModel.searchMosques('');
    setState(() {});
  }

  void _centerOnMosque(Mosque mosque) {
    widget.viewModel.selectMosque(mosque);
    try {
      _mapController.move(LatLng(mosque.latitude, mosque.longitude), 15.0);
    } catch (_) {
      // Ignore if map controller is not attached yet
    }
  }

  void _adjustZoom(double delta) {
    try {
      final nextZoom = (_mapController.camera.zoom + delta).clamp(3.0, 18.0);
      _mapController.move(_mapController.camera.center, nextZoom);
    } catch (_) {
      // Ignore if map controller is not attached yet
    }
  }

  // ── Location Services & Permissions ─────────────────────────────────────────

  Future<Position> _resolveCurrentPosition() async {
    if (kIsWeb) {
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: WebSettings(
            accuracy: LocationAccuracy.high,
            maximumAge: const Duration(minutes: 2),
          ),
        ).timeout(const Duration(seconds: 6));
      } catch (_) {
        // Desktop browsers often fail on high accuracy; fall back to medium accuracy
        return await Geolocator.getCurrentPosition(
          locationSettings: WebSettings(
            accuracy: LocationAccuracy.medium,
            maximumAge: const Duration(minutes: 10),
          ),
        ).timeout(const Duration(seconds: 8));
      }
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      ).timeout(const Duration(seconds: 12));
    } catch (_) {
      try {
        return await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 8),
          ),
        ).timeout(const Duration(seconds: 10));
      } catch (_) {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) return lastKnown;
        rethrow;
      }
    }
  }

  Future<bool> _ensureLocationPermission() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showLocationSnackBar(
        'Location services are disabled. Please turn on GPS / Location.',
        backgroundColor: Colors.orange.shade700,
        action: kIsWeb
            ? null
            : SnackBarAction(
                label: 'Settings',
                onPressed: Geolocator.openLocationSettings,
                textColor: Colors.white,
              ),
      );
      return false;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      permission = await Geolocator.requestPermission();
      // On web, re-query actual browser permission state when requestPermission reports deniedForever
      if (kIsWeb && permission == LocationPermission.deniedForever) {
        permission = await Geolocator.checkPermission();
      }
    }

    if (permission == LocationPermission.denied) {
      _showLocationSnackBar(
        'Location permission is required to find your location.',
        backgroundColor: Colors.orange.shade700,
      );
      return false;
    }

    if (permission == LocationPermission.deniedForever) {
      _showLocationSnackBar(
        kIsWeb
            ? 'Location is blocked in your browser. Allow Location in site settings and try again.'
            : 'Location permission is permanently denied. Please enable it in settings.',
        backgroundColor: Colors.red.shade700,
        action: kIsWeb
            ? null
            : SnackBarAction(
                label: 'Settings',
                onPressed: Geolocator.openAppSettings,
                textColor: Colors.white,
              ),
      );
      return false;
    }

    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<void> _goToMyLocation() async {
    if (_locationRequested) return;
    setState(() => _locationRequested = true);

    try {
      if (!await _ensureLocationPermission()) return;

      final pos = await _resolveCurrentPosition();
      if (!mounted) return;

      final userLoc = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _userLocation = userLoc;
        _locationRequested = false;
      });

      try {
        _mapController.move(userLoc, 14.5);
      } catch (_) {}

      _showLocationSnackBar(
        'Location found! Loading nearby mosques...',
        backgroundColor: AppConstants.primary,
        duration: const Duration(seconds: 2),
      );

      await widget.viewModel.relocateUser(pos.latitude, pos.longitude);
      if (!mounted) return;

      final count = widget.viewModel.mosques.length;
      _showLocationSnackBar(
        count > 0
            ? 'Found $count nearby mosques.'
            : 'No nearby mosques found in this area.',
        backgroundColor: count > 0
            ? AppConstants.primary
            : Colors.orange.shade700,
        duration: const Duration(seconds: 3),
      );
    } on PermissionDeniedException {
      _showLocationSnackBar(
        kIsWeb
            ? 'Location access was denied by the browser. Please allow Location in site settings.'
            : 'Location permission denied.',
        backgroundColor: Colors.red.shade700,
      );
    } on LocationServiceDisabledException {
      _showLocationSnackBar(
        'Location services are turned off. Please enable GPS / Location.',
        backgroundColor: Colors.orange.shade700,
      );
    } catch (_) {
      _showLocationSnackBar(
        kIsWeb
            ? 'Could not get your location in the browser. Make sure Windows Location Services are enabled or test on an Android device/emulator.'
            : 'Could not get your location. Please check your GPS or try again.',
        backgroundColor: Colors.orange.shade700,
      );
    } finally {
      if (mounted && _locationRequested) {
        setState(() => _locationRequested = false);
      } else {
        _locationRequested = false;
      }
    }
  }

  void _showLocationSnackBar(
    String message, {
    required Color backgroundColor,
    Duration duration = const Duration(seconds: 4),
    SnackBarAction? action,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: backgroundColor,
          duration: duration,
          action: action,
        ),
      );
  }

  // ── UI Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final mosques = widget.viewModel.mosques;
          final selected = widget.viewModel.selectedMosque;

          return Stack(
            children: [
              _buildMap(mosques, selected),
              MapSearchHeader(
                searchController: _searchController,
                viewModel: widget.viewModel,
                hasVisibleMosques: mosques.isNotEmpty,
                onSearchChanged: _onSearchChanged,
                onClearSearch: _clearSearch,
              ),
              if (widget.viewModel.isLoading)
                Positioned(
                  top: MediaQuery.of(context).padding.top,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor: AppConstants.primaryLight.withValues(
                      alpha: 0.3,
                    ),
                    color: AppConstants.primary,
                  ),
                ),
              if (selected != null)
                SelectedMosqueCard(
                  mosque: selected,
                  viewModel: widget.viewModel,
                ),
              MapFloatingControls(
                isLocating: _locationRequested,
                onLocate: _goToMyLocation,
                onZoomIn: () => _adjustZoom(1.0),
                onZoomOut: () => _adjustZoom(-1.0),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMap(List<Mosque> mosques, Mosque? selected) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: const LatLng(
          AppConstants.egyptCenterLat,
          AppConstants.egyptCenterLon,
        ),
        initialZoom: AppConstants.egyptZoom,
        maxZoom: 18,
        minZoom: 3,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all,
        ),
        onTap: (_, _) => widget.viewModel.clearSelectedMosque(),
      ),
      children: [
        TileLayer(
          urlTemplate: AppConstants.osmTileUrl,
          userAgentPackageName: AppConstants.userAgentPackageName,
          maxNativeZoom: 18,
          tileDisplay: const TileDisplay.fadeIn(),
        ),
        MarkerLayer(
          markers: [
            if (_userLocation != null)
              Marker(
                point: _userLocation!,
                width: 50,
                height: 50,
                child: const UserLocationMarker(),
              ),
            ...mosques.map((mosque) {
              final isSelected = selected?.id == mosque.id;
              return Marker(
                point: LatLng(mosque.latitude, mosque.longitude),
                width: isSelected ? 50 : 40,
                height: isSelected ? 60 : 50,
                child: MosquePinMarker(
                  markerColor: widget.viewModel.getMosqueMarkerColor(mosque),
                  isSelected: isSelected,
                  onTap: () => _centerOnMosque(mosque),
                ),
              );
            }),
          ],
        ),
        const RichAttributionWidget(
          attributions: [TextSourceAttribution('OpenStreetMap contributors')],
        ),
      ],
    );
  }
}
