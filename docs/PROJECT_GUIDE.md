# Project Architecture Guide

## Overview
This project follows **Clean Architecture** principles combined with the **MVVM (Model-View-ViewModel)** pattern for the presentation layer.

## Folder Structure
- `lib/domain`: Pure business logic (entities, repository interfaces, use cases).
- `lib/data`: Data layer implementations (models, datasources, repository impls).
- `lib/ui`: Presentation layer (features, viewmodels, views, shared widgets).
- `lib/l10n`: Localization resources (.arb files).

## Data Flow
1. UI triggers an action in the `ViewModel`.
2. `ViewModel` calls a `Service` (replaced Usecase for direct API access).
3. `Service` communicates with external APIs (Overpass, Nominatim, AlAdhan).
4. Data is mapped from raw API response to `Entity` and returned to the UI.

## Key Services

### MosqueService (`lib/services/mosque_service.dart`)
- Handles all mosque-related API calls
- `getNearbyMosques()`: Queries Overpass API for mosques near coordinates
- `searchMosques()`: First tries Nominatim geocoding, then Overpass name search
- Returns `List<Mosque>` entities

### PrayerTimesService (`lib/services/prayer_times_service.dart`)
- Handles AlAdhan API integration
- `getPrayerTimes()`: Fetches daily prayer times for given coordinates
- `getLocationName()`: Reverse geocodes coordinates using Nominatim
- Uses Egyptian General Authority method (method 5) by default

## Architecture Layers

### Domain Layer
```
domain/
├── entities/
│   ├── mosque.dart          # Core mosque data model
│   ├── prayer_times.dart    # Prayer times entity
│   └── prayer_times_model.dart # API response parsing
├── repositories/
│   ├── mosque_repository.dart      # Interface (kept for compat)
│   └── favorites_repository.dart   # Favorites interface
└── usecases/
    └── get_nearby_mosques_usecase.dart # Legacy, kept for compat
```

### Data Layer
```
data/
├── datasources/
│   └── mosque_datasource.dart       # Raw HTTP calls (legacy)
└── repositories/
    └── favorites_repository_impl.dart # SharedPreferences persistence
```

### UI Layer
```
ui/
├── features/
│   └── mosque_discovery/
│       ├── view_models/
│       │   └── mosque_view_model.dart  # Main state manager
│       └── views/
│           ├── map_screen.dart          # Interactive map
│           └── mosque_discovery_view.dart (compat shim)
├── screens/
│   ├── splash/
│   ├── onboarding/
│   ├── auth/
│   ├── home/
│   ├── search/
│   ├── mosque_details/
│   ├── prayer_times/
│   ├── favorites/
│   ├── profile/
│   └── settings/
└── shared/
    ├── constants.dart
    └── widgets/
        ├── loading_widget.dart
        ├── mosque_card.dart
        └── filter_chips.dart
```

## State Management
- **ViewModel Pattern**: `MosqueViewModel` extends `ChangeNotifier`
- **State**: mosques list, favoriteIds, isLoading, errorMessage, selectedMosque, filter
- **Reactivity**: `ListenableBuilder` in UI components

## Dependencies
| Package | Version | Purpose |
|---------|---------|---------|
| flutter_map | 7.0.2 | Interactive maps |
| latlong2 | 0.9.1 | LatLng utilities |
| dio | 5.7.0 | HTTP client |
| shared_preferences | 2.3.3 | Local storage |
| url_launcher | 6.3.1 | External navigation |
| equatable | 2.0.7 | Value equality |
| geolocator | ^14.1.2 | Location services |

## API Integration

### Overpass API
- Base URL: `https://overpass-api.de/api/interpreter`
- Used for: Mosque discovery, name search
- Rate limit: ~1 request/second recommended
- Timeout: 15 seconds

### Nominatim API
- Base URL: `https://nominatim.openstreetmap.org`
- Used for: Geocoding (place name → coordinates), reverse geocoding
- Requires: `User-Agent: MosqueFinder/1.0` header
- Rate limit: 1 request/second

### AlAdhan API
- Base URL: `https://api.aladhan.com/v1`
- Used for: Prayer times
- Method: 5 (Egyptian General Authority)
- No authentication required

## Testing
```bash
# Run tests
flutter test

# Analyze code
flutter analyze

# Format code
dart format .
```

## Build Configuration
- Minimum Flutter version: 3.0.0
- Target platforms: Android, iOS
- Localization: English (en), Arabic (ar)

## Future Enhancements
1. Real-time Geolocator integration
2. Firebase Authentication
3. Cloud sync for favorites
4. Push notifications for prayer times
5. Qibla compass feature
6. Offline mode with local caching
7. CI/CD pipeline
