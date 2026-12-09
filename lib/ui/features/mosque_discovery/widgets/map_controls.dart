import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Glowing blue indicator marking the user's current GPS coordinates on the map.
class UserLocationMarker extends StatelessWidget {
  const UserLocationMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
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
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          child: const Icon(
            Icons.location_on,
            color: Color(0xFF1976D2),
            size: 24,
          ),
        ),
      ],
    );
  }
}

/// Circular mosque marker pin styled by size color and selection state.
class MosquePinMarker extends StatelessWidget {
  final Color markerColor;
  final bool isSelected;
  final VoidCallback onTap;

  const MosquePinMarker({
    super.key,
    required this.markerColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : markerColor,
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
          color: isSelected ? AppConstants.primary : Colors.white,
          size: 22,
        ),
      ),
    );
  }
}

/// Bottom-left My Location button and bottom-right Zoom In / Zoom Out buttons.
class MapFloatingControls extends StatelessWidget {
  final bool isLocating;
  final VoidCallback onLocate;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const MapFloatingControls({
    super.key,
    required this.isLocating,
    required this.onLocate,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        Positioned(
          bottom: 32,
          left: 16,
          child: FloatingActionButton(
            heroTag: 'locate_btn',
            onPressed: onLocate,
            backgroundColor: theme.colorScheme.surface,
            foregroundColor: theme.colorScheme.primary,
            elevation: 4,
            tooltip: 'My Location',
            child: isLocating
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
        Positioned(
          bottom: 32,
          right: 16,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.small(
                heroTag: 'zoom_in_btn',
                onPressed: onZoomIn,
                backgroundColor: theme.colorScheme.surface,
                foregroundColor: theme.colorScheme.primary,
                elevation: 4,
                tooltip: 'Zoom In',
                child: const Icon(Icons.add),
              ),
              const SizedBox(height: 8),
              FloatingActionButton.small(
                heroTag: 'zoom_out_btn',
                onPressed: onZoomOut,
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
  }
}
