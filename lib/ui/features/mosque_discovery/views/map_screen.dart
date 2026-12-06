import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/filter_chips.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_filter_sheet.dart';
import '../view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/screens/mosque_details/mosque_details_screen.dart';

class MapScreen extends StatefulWidget {
  final MosqueViewModel viewModel;

  const MapScreen({super.key, required this.viewModel});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;
  bool _locationRequested = false;
  LatLng? _userLocation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 400), () {
      widget.viewModel.searchMosques(query);
    });
  }

  void _centerOnMosque(Mosque mosque) {
    widget.viewModel.selectMosque(mosque);
    try {
      _mapController.move(
        LatLng(mosque.latitude, mosque.longitude),
        15.0,
      );
    } catch (_) {
      // MapController not ready yet
    }
  }

  void _zoomIn() {
    try {
      final currentZoom = _mapController.camera.zoom;
      if (currentZoom < 18.0) {
        _mapController.move(
          _mapController.camera.center,
          (currentZoom + 1.0).clamp(3.0, 18.0),
        );
      }
    } catch (_) {}
  }

  void _zoomOut() {
    try {
      final currentZoom = _mapController.camera.zoom;
      if (currentZoom > 3.0) {
        _mapController.move(
          _mapController.camera.center,
          (currentZoom - 1.0).clamp(3.0, 18.0),
        );
      }
    } catch (_) {}
  }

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
        // Desktop browsers often fail or time out on enableHighAccuracy: true;
        // fall back to network/cached accuracy.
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

  Future<void> _goToMyLocation() async {
    if (_locationRequested) return;
    setState(() => _locationRequested = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showLocationSnackBar(
          'Location services are disabled. Please turn on GPS / Location.',
          backgroundColor: Colors.orange.shade700,
          action: kIsWeb
              ? null
              : SnackBarAction(
                  label: 'Settings',
                  onPressed: () => Geolocator.openLocationSettings(),
                  textColor: Colors.white,
                ),
        );
        return;
      }

      LocationPermission resolvedPermission = await Geolocator.checkPermission();

      if (resolvedPermission == LocationPermission.denied ||
          resolvedPermission == LocationPermission.unableToDetermine) {
        resolvedPermission = await Geolocator.requestPermission();
        // On web, geolocator_web's requestPermission() calls getCurrentPosition()
        // and returns deniedForever on any error even when the user clicked Allow.
        // Re-querying checkPermission() reads the actual browser permission state.
        if (kIsWeb && resolvedPermission == LocationPermission.deniedForever) {
          resolvedPermission = await Geolocator.checkPermission();
        }
      }

      if (resolvedPermission == LocationPermission.denied) {
        _showLocationSnackBar(
          'Location permission is required to find your location.',
          backgroundColor: Colors.orange.shade700,
        );
        return;
      }

      if (resolvedPermission == LocationPermission.deniedForever) {
        _showLocationSnackBar(
          kIsWeb
              ? 'Location is blocked in your browser. Allow Location in site settings and try again.'
              : 'Location permission is permanently denied. Please enable it in settings.',
          backgroundColor: Colors.red.shade700,
          action: kIsWeb
              ? null
              : SnackBarAction(
                  label: 'Settings',
                  onPressed: () => Geolocator.openAppSettings(),
                  textColor: Colors.white,
                ),
        );
        return;
      }

      if (resolvedPermission == LocationPermission.whileInUse ||
          resolvedPermission == LocationPermission.always) {
        final pos = await _resolveCurrentPosition();

        if (!mounted) return;

        final userLoc = LatLng(pos.latitude, pos.longitude);
        setState(() {
          _userLocation = userLoc;
          _locationRequested = false;
        });

        try {
          _mapController.move(userLoc, 14.5);
        } catch (_) {
          // MapController not ready yet
        }

        _showLocationSnackBar(
          'Location found! Loading nearby mosques...',
          backgroundColor: AppConstants.primary,
          duration: const Duration(seconds: 2),
        );

        await widget.viewModel.relocateUser(
          pos.latitude,
          pos.longitude,
        );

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
      }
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final mosques = widget.viewModel.mosques;
          final selected = widget.viewModel.selectedMosque;

          return Stack(
            children: [
              // ── Interactive Map ──────────────────────────────────────────
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: LatLng(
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
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.mosquefinder.app',
                    maxNativeZoom: 18,
                    tileDisplay: const TileDisplay.fadeIn(),
                  ),

                  // Mosque & User Location Markers
                  MarkerLayer(
                    markers: [
                      // User\'s current location glowing marker
                      if (_userLocation != null)
                        Marker(
                          point: _userLocation!,
                          width: 50,
                          height: 50,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.blue.withValues(alpha: 0.28),
                                ),
                              ),
                                  Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                ),
                                child: Icon(Icons.location_on, color: Color(0xFF1976D2), size: 24),
                              ),
                            ],
                          ),
                        ),

                      // Mosque markers
                      ...mosques.map((mosque) {
                        final isSelected = selected?.id == mosque.id;
                        final markerColor = widget.viewModel.getMosqueMarkerColor(mosque);
                        return Marker(
                          point: LatLng(mosque.latitude, mosque.longitude),
                          width: isSelected ? 50 : 40,
                          height: isSelected ? 60 : 50,
                          child: GestureDetector(
                            onTap: () => _centerOnMosque(mosque),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : markerColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.mosque,
                                color: isSelected
                                    ? AppConstants.primary
                                    : Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),

                  // OSM attribution
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),

              // ── Search bar, quick filter chips & status banners ──────────
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Card(
                        elevation: 4,
                        shadowColor: Colors.black26,
                        color: theme.cardTheme.color ?? theme.colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF2A3E33)
                                : AppConstants.border,
                            width: 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                style: TextStyle(
                                  color: theme.colorScheme.onSurface,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search mosques in Egypt...',
                                  hintStyle: TextStyle(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.55),
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search,
                                    color: theme.colorScheme.primary,
                                  ),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: Icon(
                                            Icons.clear,
                                            color: theme.colorScheme.onSurface
                                                .withValues(alpha: 0.6),
                                          ),
                                          onPressed: () {
                                            _searchController.clear();
                                            widget.viewModel.searchMosques('');
                                            setState(() {});
                                          },
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  fillColor: Colors.transparent,
                                  filled: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                ),
                                onChanged: (v) {
                                  _onSearchChanged(v);
                                  setState(() {});
                                },
                              ),
                            ),
                            const SizedBox(width: 4),
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: MosqueFilterButton(
                                viewModel: widget.viewModel,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilterChipsRow(
                      viewModel: widget.viewModel,
                      elevatedCards: true,
                    ),
                    if (mosques.isEmpty &&
                        widget.viewModel.filter.isActive &&
                        !widget.viewModel.isLoading)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Material(
                          elevation: 3,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: theme.cardTheme.color ??
                                  theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF2A3E33)
                                    : AppConstants.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.filter_alt_off,
                                  size: 18,
                                  color: Colors.orange.shade700,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    Localizations.localeOf(
                                              context,
                                            ).languageCode ==
                                            'ar'
                                        ? 'لا توجد مساجد تطابق الفلاتر المختارة'
                                        : 'No mosques match your selected filters',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: widget.viewModel.clearFilters,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    Localizations.localeOf(
                                              context,
                                            ).languageCode ==
                                            'ar'
                                        ? 'مسح'
                                        : 'Reset',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (widget.viewModel.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Material(
                          elevation: 2,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2016)
                                  : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark
                                    ? Colors.orange.shade800
                                    : Colors.orange.shade200,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.wifi_off,
                                  color: Colors.orange.shade700,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Showing cached mosque data — live data unavailable',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.refresh, size: 18),
                                  onPressed: () =>
                                      widget.viewModel.fetchNearbyMosques(),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Slim loading bar ─────────────────────────────────────────
              if (widget.viewModel.isLoading)
                Positioned(
                  top: MediaQuery.of(context).padding.top,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    backgroundColor:
                        AppConstants.primaryLight.withValues(alpha: 0.3),
                    color: AppConstants.primary,
                  ),
                ),

              // ── Selected mosque card ──────────────────────────────────────
              if (selected != null)
                Positioned(
                  bottom: 132,
                  left: 16,
                  right: 16,
                  child: Card(
                    elevation: 8,
                    shadowColor: Colors.black38,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isDark ? const Color(0xFF2A3E33) : AppConstants.border,
                        width: 0.5,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppConstants.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.mosque,
                                  color: AppConstants.primary,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      selected.name,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      selected.address,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (selected.distanceKm > 0) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        '${selected.distanceKm.toStringAsFixed(1)} km away',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.close,
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                ),
                                onPressed: () => widget.viewModel.clearSelectedMosque(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => MosqueDetailsScreen(
                                          mosque: selected,
                                          viewModel: widget.viewModel,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.info_outline, size: 18),
                                  label: const Text('View Details'),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: widget.viewModel.isFavorite(selected.id)
                                      ? Colors.red.withValues(alpha: 0.12)
                                      : theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF2A3E33) : AppConstants.border,
                                  ),
                                ),
                                child: IconButton(
                                  icon: Icon(
                                    widget.viewModel.isFavorite(selected.id)
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: widget.viewModel.isFavorite(selected.id)
                                        ? Colors.red
                                        : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                    size: 22,
                                  ),
                                  onPressed: () => widget.viewModel.toggleFavorite(selected),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── My Location Button (Fixed bottom-left) ────────────────────
              Positioned(
                bottom: 32,
                left: 16,
                child: FloatingActionButton(
                  heroTag: 'locate_btn',
                  onPressed: _goToMyLocation,
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: theme.colorScheme.primary,
                  elevation: 4,
                  tooltip: 'My Location',
                  child: _locationRequested
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : const Icon(Icons.my_location),
                ),
              ),

              
              // ── Map Zoom In / Zoom Out Controls (Fixed bottom-right) ──────
              Positioned(
                bottom: 32,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FloatingActionButton.small(
                      heroTag: 'zoom_in_btn',
                      onPressed: _zoomIn,
                      backgroundColor: theme.colorScheme.surface,
                      foregroundColor: theme.colorScheme.primary,
                      elevation: 4,
                      tooltip: 'Zoom In',
                      child: const Icon(Icons.add),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton.small(
                      heroTag: 'zoom_out_btn',
                      onPressed: _zoomOut,
                      backgroundColor: theme.colorScheme.surface,
                      foregroundColor: theme.colorScheme.primary,
                      elevation: 4,
                      tooltip: 'Zoom Out',
                      child: const Icon(Icons.remove),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
