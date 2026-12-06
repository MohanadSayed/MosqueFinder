# Mosque Finder

A cross-platform Flutter application for discovering mosques, viewing accurate prayer times, and managing favorite mosques with cloud sync via Supabase and real-time OpenStreetMap data.

## Features

- **Interactive Map**: OpenStreetMap-powered map (`flutter_map`) centered on Egypt with size-coded mosque markers and GPS/browser location support via `geolocator`
- **Mosque Search & Filtering**: Real-time mosque discovery and search via Overpass API and Nominatim geocoding (supports Arabic and English queries), with size, proximity, and favorites filters, plus curated fallback data
- **Prayer Times & Qibla**: Daily prayer times calculated with the AlAdhan API using the Egyptian General Authority of Survey method (Method 5) and Qibla direction calculation
- **Cloud Authentication & Profile**: Email/password sign-up, sign-in, password recovery (`mosquefinder://reset-password` deep link / web redirect), and avatar uploads stored in Supabase Auth & Storage, with local `SharedPreferences` fallback
- **Favorites with Cloud Sync**: Save favorite mosques synced to Supabase (`favorite_mosques` table with Row Level Security) for signed-in users, backed by local cache
- **Mosque Details & Directions**: View mosque metadata, facilities, and launch external maps for turn-by-turn directions via `url_launcher`
- **Bilingual (EN / AR)**: Full English (LTR) and Arabic (RTL) localization generated with `flutter gen-l10n`
- **Light & Dark Mode**: Material 3 light and dark themes persisted locally

## Tech Stack

- **Framework**: Flutter (Material 3)
- **Language**: Dart (`sdk: ^3.11.4`)
- **Backend & Auth**: `supabase_flutter ^2.16.0` (Auth, PostgreSQL with RLS, Storage)
- **Maps & Location**: `flutter_map 7.0.2`, `latlong2 0.9.1`, `geolocator ^14.1.2`
- **Networking**: `dio 5.7.0`
- **Local Persistence**: `shared_preferences 2.3.3`
- **State Management & Utilities**: `ChangeNotifier` / `provider 6.1.2`, `equatable 2.0.7`, `url_launcher 6.3.1`, `image_picker ^1.2.4`, `intl`

## Data Sources & External APIs

- **Map Tiles**: OpenStreetMap contributors
- **Mosque Data**: OpenStreetMap Overpass API (`https://overpass-api.de/api/interpreter`)
- **Geocoding**: OpenStreetMap Nominatim (`https://nominatim.openstreetmap.org`)
- **Prayer Times**: AlAdhan API (`https://api.aladhan.com/v1`, Method 5 — Egyptian General Authority)
- **Backend**: Supabase (Authentication, `profiles` & `favorite_mosques` tables, `avatars` storage bucket)

## Getting Started

### Prerequisites

- Flutter SDK (with Dart SDK `^3.11.4`)
- Android Studio / Android SDK (for Android builds) or Xcode (for iOS/macOS builds)
- A Supabase project (optional — falls back to local `SharedPreferences` mode if not configured)

### Supabase Setup

1. Create a project in [Supabase](https://supabase.com/).
2. Open **SQL Editor -> New Query** and run the entire [`supabase/schema.sql`](supabase/schema.sql) script. This creates:
   - `public.profiles` table + auto-creation trigger on `auth.users`
   - `public.favorite_mosques` table with Row Level Security (RLS) policies
   - Public `avatars` storage bucket with authenticated upload/update/delete policies
3. Configure connection values in [`lib/core/config/supabase_config.dart`](lib/core/config/supabase_config.dart) or pass them at build/run time via `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-or-publishable-key
```

### Installation & Running

```bash
# Clone the repository
git clone <repository-url>
cd MosqueFinder_App

# Install dependencies
flutter pub get

# Generate localization files (if ARB files changed)
flutter gen-l10n

# Run the app
flutter run
```

### Build for Release

```bash
# Android APK
flutter build apk --release

# Android App Bundle (Google Play)
flutter build appbundle --release

# iOS
flutter build ios --release

# Web
flutter build web --release
```

## Project Structure

### Repository Root

```text
MosqueFinder_App/
├── android/                  # Android native project & Gradle configuration
├── ios/                      # iOS native project & Xcode configuration
├── web/                      # Web entry point & PWA manifest/icons
├── windows/                  # Windows desktop runner
├── linux/                    # Linux desktop runner
├── macos/                    # macOS desktop runner
├── assets/
│   └── logo/                 # App icon (app_icon.png) & SVG logo (mosque_logo.svg)
├── design/
│   └── references/           # UI/UX design boards and screen references
├── docs/                     # Architecture, audit, auth setup, and bug fix reports
├── lib/                      # Flutter application source code
├── scripts/                  # Python helper scripts for search fixes & l10n updates
├── supabase/
│   └── schema.sql            # Supabase tables, triggers, RLS policies & storage setup
├── test/                     # Unit and widget tests + mocks
├── analysis_options.yaml     # Dart analyzer & flutter_lints configuration
├── l10n.yaml                 # Flutter localization generator configuration
├── pubspec.yaml              # Project metadata, dependencies & assets
└── README.md                 # Project documentation
```

### Application Source (`lib/`)

The app follows a layered architecture separating `core`, `domain`, `data`, `services`, `l10n`, and `ui`:

```text
lib/
├── main.dart                                  # App entry point, Supabase init, AppSettings & DI setup
├── core/
│   ├── service_locator.dart                   # Static ServiceLocator for MosqueViewModel access
│   ├── config/
│   │   └── supabase_config.dart               # Supabase URL, anon key & password reset redirect URL
│   ├── theme/
│   │   └── app_theme.dart                     # Material 3 light & dark ThemeData definitions
│   └── utils/
│       ├── avatar_picker.dart                 # Cross-platform profile image picker helper
│       └── map_launcher.dart                  # External maps / directions launcher
├── domain/
│   ├── entities/
│   │   ├── mosque.dart                        # Mosque entity, MosqueSize, facilities & filter helpers
│   │   ├── prayer_times.dart                  # PrayerTimes entity & Qibla direction data
│   │   ├── prayer_times_model.dart            # Prayer times API response model
│   │   └── user_session.dart                  # Authenticated/guest user session entity
│   ├── repositories/
│   │   ├── favorites_repository.dart          # Favorites repository contract
│   │   └── mosque_repository.dart             # Mosque repository contract
│   └── usecases/
│       └── get_nearby_mosques_usecase.dart    # Use case for fetching nearby mosques
├── data/
│   ├── datasources/
│   │   └── mosque_datasource.dart             # Legacy/compatibility data source
│   ├── models/
│   │   └── mosque_model.dart                  # Mosque JSON serialization model
│   └── repositories/
│       ├── favorites_repository_impl.dart     # Supabase + SharedPreferences favorites persistence
│       └── mosque_repository_impl.dart        # Mosque repository implementation
├── services/
│   ├── mosque_service.dart                    # Overpass API + Nominatim search & fallback mosques
│   ├── prayer_times_service.dart              # AlAdhan API client & reverse geocoding
│   ├── theme_service.dart                     # Dark mode, language, calculation method & reminder prefs
│   └── user_session_service.dart              # Supabase Auth, profile sync, avatar upload & local fallback
├── l10n/
│   ├── app_en.arb                             # English translation strings (template)
│   ├── app_ar.arb                             # Arabic translation strings
│   ├── app_localizations.dart                 # Generated localization base delegate
│   ├── app_localizations_en.dart              # Generated English localizations
│   └── app_localizations_ar.dart              # Generated Arabic localizations
└── ui/
    ├── features/
    │   ├── home_screen.dart                   # Feature wrapper/export for home
    │   ├── favorites/views/
    │   │   └── favorites_view.dart            # Favorites view implementation
    │   ├── mosque_details/views/
    │   │   └── mosque_details_view.dart       # Mosque details view implementation
    │   ├── mosque_discovery/
    │   │   ├── view_models/
    │   │   │   └── mosque_view_model.dart     # ChangeNotifier managing mosques, filters & favorites
    │   │   └── views/
    │   │       ├── map_screen.dart            # Interactive map, GPS button & mosque markers
    │   │       └── mosque_discovery_view.dart # Compatibility view wrapper
    │   └── settings/views/
    │       └── settings_view.dart             # Settings view implementation
    ├── screens/
    │   ├── auth/
    │   │   ├── login_screen.dart              # Email/password login & forgot password flow
    │   │   ├── register_screen.dart           # New account registration
    │   │   └── reset_password_screen.dart     # Password recovery & update screen
    │   ├── favorites/
    │   │   └── favorites_screen.dart          # Saved mosques tab
    │   ├── home/
    │   │   └── app_home.dart                  # 5-tab bottom navigation shell (Map, Search, Favorites, Prayer Times, Profile)
    │   ├── mosque_details/
    │   │   └── mosque_details_screen.dart     # Mosque details screen
    │   ├── onboarding/
    │   │   └── onboarding_screen.dart         # First-launch onboarding slides
    │   ├── prayer_times/
    │   │   └── prayer_times_screen.dart       # Daily prayer times & Qibla screen
    │   ├── profile/
    │   │   └── profile_screen.dart            # User profile, avatar management & sign out
    │   ├── search/
    │   │   └── search_screen.dart             # Search bar & filterable mosque list
    │   ├── settings/
    │   │   └── settings_screen.dart           # Theme, language & app settings
    │   └── splash/
    │       └── splash_screen.dart             # Launch splash screen
    └── shared/
        ├── constants.dart                     # Brand colors, API endpoints, Egypt map bounds & spacing tokens
        └── widgets/
            ├── filter_chips.dart              # Quick filter chip bar
            ├── loading_widget.dart            # Reusable loading indicator
            ├── mosque_card.dart               # Mosque list item card
            ├── mosque_filter_sheet.dart       # Bottom sheet for advanced mosque filtering
            └── user_avatar.dart               # User avatar display widget
```

### Tests (`test/`)

```text
test/
├── mocks/                                     # Mock classes for services & repositories
├── map_launcher_test.dart
├── mosque_discovery_test.dart
├── mosque_service_test.dart
├── mosque_view_model_test.dart
├── user_session_and_favorites_test.dart
└── widget_test.dart
```

## Testing & Static Analysis

```bash
# Run all tests
flutter test

# Run tests with coverage
flutter test --coverage

# Run static analyzer
flutter analyze
```

## Localization

Localization is configured in [`l10n.yaml`](l10n.yaml) with English (`en`) and Arabic (`ar`):

1. Update [`lib/l10n/app_en.arb`](lib/l10n/app_en.arb) and [`lib/l10n/app_ar.arb`](lib/l10n/app_ar.arb).
2. Regenerate the Dart localization classes:
   ```bash
   flutter gen-l10n
   ```

## Design System

Defined in [`lib/ui/shared/constants.dart`](lib/ui/shared/constants.dart) and [`lib/core/theme/app_theme.dart`](lib/core/theme/app_theme.dart):

- **Light Palette**: Primary `#2E7D32`, Primary Light `#A5D6A7`, Background `#F8FAF8`, Surface `#FFFFFF`, Text Primary `#1F2937`, Text Secondary `#6B7280`, Border `#E5E7EB`
- **Dark Palette**: Primary `#4CAF50`, Background `#111915`, Surface `#1A2620`, Text Primary `#E8F5E9`, Text Secondary `#A3B8AC`, Border `#273930`
- **Spacing Scale**: `xs: 4`, `sm: 8`, `md: 16`, `lg: 24`, `xl: 32`
- **Corner Radii**: `small: 8`, `medium: 12`, `large: 16`, `full: 999`

## License

MIT License

## Credits

- Map tiles: [OpenStreetMap contributors](https://www.openstreetmap.org/copyright)
- Mosque data: [OpenStreetMap Overpass API](https://wiki.openstreetmap.org/wiki/Overpass_API)
- Prayer times: [AlAdhan API](https://aladhan.com/prayer-times-api)
- Backend & Auth: [Supabase](https://supabase.com/)
