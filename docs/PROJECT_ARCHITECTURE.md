# Mosque Finder — Project Architecture & Technical Guide

## Overview

Mosque Finder is a Flutter application designed for Muslims in Egypt to find nearby mosques, check accurate prayer times calculated via the Egyptian General Authority of Survey, view directions, and manage saved mosques.

---

## Architecture Pattern

The application follows a clean layered architecture with domain-driven principles:

```
lib/
├── core/
│   ├── service_locator.dart       # Static ServiceLocator for dependency injection
│   └── theme/
│       └── app_theme.dart         # Material 3 light & dark theme definitions
├── data/
│   ├── datasources/
│   │   └── mosque_datasource.dart # Overpass API & Nominatim data source
│   ├── models/
│   │   └── mosque_model.dart      # JSON serializable data transfer objects
│   └── repositories/
│       ├── favorites_repository_impl.dart  # SharedPreferences persistence
│       └── mosque_repository_impl.dart     # Domain-to-data mapping
├── domain/
│   ├── entities/
│   │   ├── mosque.dart            # Mosque business entity (Equatable)
│   │   ├── prayer_times.dart      # Prayer times entity
│   │   └── user_session.dart      # User authentication session entity
│   └── repositories/
│       ├── favorites_repository.dart       # Abstract repository contracts
│       └── mosque_repository.dart
├── l10n/                          # Internationalization (Arabic RTL & English LTR)
│   ├── app_ar.arb
│   └── app_en.arb
├── services/
│   ├── mosque_service.dart        # Overpass API client with local fallback
│   ├── prayer_times_service.dart  # AlAdhan API client (Egyptian Method 5)
│   ├── theme_service.dart         # Settings & theme local preferences
│   └── user_session_service.dart  # Session storage & auth state
└── ui/
    ├── features/
    │   └── mosque_discovery/
    │       ├── view_models/mosque_view_model.dart # State management (ChangeNotifier)
    │       └── views/map_screen.dart              # Interactive OpenStreetMap
    ├── screens/
    │   ├── auth/                  # Login & Registration screens
    │   ├── favorites/             # Saved mosques list
    │   ├── home/                  # AppHome with 5-tab bottom navigation
    │   ├── mosque_details/        # Detailed mosque view & directions
    │   ├── onboarding/            # Welcome & onboarding screens
    │   ├── prayer_times/          # Daily prayer times & countdown
    │   ├── profile/               # User profile & account overview
    │   ├── search/                # Mosque search & filter chips
    │   ├── settings/              # Theme, language, & location settings
    │   └── splash/                # Animated splash screen
    └── shared/                    # Reusable widgets & design constants
```

---

## State Management & Reactivity

- **Global Settings & Theme:** Managed by `AppSettings` notifier in `main.dart`, accessed through `BuildContext.appSettings` via `_AppSettingsInheritedWidget`. Modifying theme or locale updates `MaterialApp` immediately without requiring an app restart.
- **Mosque Discovery & Search:** Managed by `MosqueViewModel` (`ChangeNotifier`). The UI observes changes via `ListenableBuilder`, preventing unneeded subtree rebuilds.
- **Local Persistence:** Handled synchronously through `SharedPreferences` for instant retrieval on startup.

---

## External APIs & Reliability

1. **OpenStreetMap Overpass API:**
   - Used for live querying of Muslim places of worship within a specified radius or bounding box.
   - Built-in graceful degradation: when the external Overpass server is slow or unavailable, `MosqueService` falls back to curated landmarks (`_knownMosquesEgypt`) so the user never sees a broken or blank screen.
2. **OpenStreetMap Tile Layer:**
   - Standard OSM raster tiles via `flutter_map` with attribution.
3. **AlAdhan Prayer Times API:**
   - Retrieves daily prayer timings using Method 5 (Egyptian General Authority of Survey).
