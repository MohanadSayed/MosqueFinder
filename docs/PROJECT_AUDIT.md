# Mosque Finder — Project Audit Report

**Date:** 2026-10-30  
**Auditor:** Senior Flutter Developer / Software Architect / QA Engineer  
**Project:** MosqueFinder App (Flutter)

---

## Executive Summary

The Mosque Finder application is a Flutter app targeting Egypt for finding nearby mosques, viewing prayer times, and managing favorites. The project follows a clean architecture pattern with domain/data/UI layers and uses Provider (ChangeNotifier) for state management, Dio for HTTP, flutter_map with OpenStreetMap for mapping, and AlAdhan API for prayer times.

The app is architecturally sound but has several critical functional issues, UI gaps compared to the reference design, and a faked authentication system.

---

## Architecture Overview

```
lib/
├── core/
│   ├── service_locator.dart         # Simple static DI locator
│   └── theme/app_theme.dart         # Material 3 light/dark themes
├── data/
│   ├── datasources/                 # (mosque_datasource.dart — empty/unused)
│   ├── models/mosque_model.dart     # Data model (fromJson)
│   └── repositories/               # Favorites + mosque repository impls
├── domain/
│   ├── entities/                    # Mosque, PrayerTimes, UserSession
│   ├── repositories/               # Abstract interfaces
│   └── usecases/                   # get_nearby_mosques_usecase (unused)
├── l10n/                           # English + Arabic localizations
├── services/                       # MosqueService, PrayerTimesService, ThemeService, UserSessionService
├── ui/
│   ├── features/                   # home_screen (duplicate), mosque_discovery, favorites, settings
│   └── screens/                    # splash, onboarding, auth, home, map, search, favorites, prayer_times, profile, settings
```

---

## Issues Found

### CRITICAL Issues

#### Issue 1: Fake Authentication System
- **Files:** `lib/ui/screens/auth/login_screen.dart`, `lib/ui/screens/auth/register_screen.dart`
- **Severity:** CRITICAL
- **Problem:** Both Login and Register use `UserSession.demo()` which creates a fake session with simulated 1-second delay. Google Sign-In is completely simulated with random names like "Ahmed", "Fatima" picked from a hardcoded array. No real authentication exists.
- **Root Cause:** No Firebase/Supabase/any auth backend integrated.
- **Fix:** Implement local "demo" auth properly documented as such. For real Google Sign-In, Firebase Auth + google_sign_in package required. Document configuration steps needed.

#### Issue 2: `init()` Called Twice on MapScreen
- **Files:** `lib/ui/features/mosque_discovery/views/map_screen.dart` line 30
- **Severity:** HIGH
- **Problem:** `MapScreen.initState()` calls `widget.viewModel.init()` which triggers `fetchNearbyMosques()`. But `main.dart` already calls `_viewModel.init()` in `_initServices()` (line 66). This causes double API requests and potential race conditions.
- **Root Cause:** `init()` is idempotent in terms of data but causes duplicate network calls.
- **Fix:** Remove the second `init()` call from `MapScreen.initState()`.

#### Issue 3: Map Screen — Infinite Loading When API Slow/Unavailable
- **Files:** `lib/ui/features/mosque_discovery/view_models/mosque_view_model.dart`
- **Severity:** HIGH
- **Problem:** `MosqueViewModel.init()` fires `fetchNearbyMosques()` in background. `_isLoading` starts `false` and is set `true` when the fetch begins. The map shows `LoadingWidget` overlaid on the map whenever `isLoading == true`. The map itself renders fine, but the loading spinner covers it. The real issue is when the Overpass API times out at 8 seconds, the view model falls back to known mosques — this works correctly. However the loading overlay on `map_screen.dart` line 298-299 covers the full screen including the map.
- **Fix:** Move the loading indicator to not cover the map; show it only in a small overlay or bottom bar. The map should always be interactive.

#### Issue 4: Onboarding Welcome Screen vs Design Reference
- **Files:** `lib/ui/screens/onboarding/onboarding_screen.dart`
- **Severity:** MEDIUM
- **Problem:** The design shows a single-page Welcome screen with a mosque illustration, "Welcome to Mosque Finder" heading, description text, and two large buttons ("Get Started" and "Login"). The current implementation shows a multi-page PageView onboarding with 3 pages, a small Login TextButton at the bottom. The Login button's style (TextButton with grey color) doesn't match the design's secondary button style.
- **Fix:** Redesign to match the reference — single welcome page OR keep the PageView but make the Login button a proper OutlinedButton below Get Started.

#### Issue 5: Login Button in Welcome Screen Is Understated
- **Files:** `lib/ui/screens/onboarding/onboarding_screen.dart` (line 99-107)
- **Severity:** MEDIUM  
- **Problem:** The Login `TextButton` looks like unimportant text. It DOES navigate correctly to `LoginScreen` but the visual hierarchy suggests it's not actionable. **IMPORTANT: The navigation works — it's a UI issue, not a functional bug.**
- **Fix:** Replace with an `OutlinedButton` matching the design reference.

#### Issue 6: Profile Screen AppBar Title Shows "Settings" Instead of "Profile"
- **Files:** `lib/ui/screens/profile/profile_screen.dart` line 72
- **Severity:** MEDIUM
- **Problem:** `appBar: AppBar(title: Text(l10n.settings))` — shows "Settings" as the title of the Profile screen.
- **Fix:** Change to `l10n.nearbyMosques` or add a dedicated profile label. Add proper profile l10n key.

#### Issue 7: ProfileScreen._initSessionService() Race Condition
- **Files:** `lib/ui/screens/profile/profile_screen.dart`
- **Severity:** MEDIUM
- **Problem:** `initState()` calls both `_initSessionService()` and `_loadSession()` as async Futures. `_loadSession()` accesses `_sessionService` which might not be initialized yet since `_initSessionService()` hasn't completed. This causes a late initialization error.
- **Root Cause:** `late UserSessionService _sessionService` is accessed before async init completes.
- **Fix:** Combine both into a single init method, or use `await` properly.

#### Issue 8: ProfileScreen Location Services Switch — Hardcoded, Non-Functional
- **Files:** `lib/ui/screens/profile/profile_screen.dart` line 215
- **Severity:** MEDIUM
- **Problem:** `trailing: const Switch(value: true, onChanged: null)` — a disabled switch hardcoded to `true`. It shows location as always enabled without checking real permission.
- **Fix:** Implement real `geolocator` permission check and link to app settings.

#### Issue 9: Settings Screen Language Change — Does Not Propagate to App
- **Files:** `lib/ui/screens/settings/settings_view.dart`, `lib/ui/screens/settings/settings_screen.dart`
- **Severity:** MEDIUM
- **Problem:** `_changeLanguage()` saves the language to SharedPreferences and calls `widget.onLanguageChanged?.call()`. But `SettingsScreen` is opened from `ProfileScreen`, which doesn't pass these callbacks. Only `main.dart` would need to rebuild the `MaterialApp` with a new locale. The callback chain is broken.
- **Fix:** Implement proper app-wide state management for locale and theme changes, or use a global notifier.

#### Issue 10: MapScreen `_goToMyLocation()` — Not Real
- **Files:** `lib/ui/features/mosque_discovery/views/map_screen.dart` line 55-61
- **Severity:** LOW
- **Problem:** Comment says "Geolocator would go here" but just centers on Egypt. The button says "Locate" implying real location.
- **Fix:** Implement real `geolocator` permission request and location centering.

#### Issue 11: Duplicate HomeScreen Widget
- **Files:** `lib/ui/features/home_screen.dart` and `lib/ui/screens/home/app_home.dart`
- **Severity:** LOW
- **Problem:** Two nearly identical home screen widgets. `app_home.dart` is used by the app; `home_screen.dart` is orphaned.
- **Fix:** Delete `lib/ui/features/home_screen.dart` (unused).

#### Issue 12: FavoritesScreen Shows Loading Spinner Even With Data
- **Files:** `lib/ui/screens/favorites/favorites_screen.dart`
- **Severity:** LOW
- **Problem:** When `viewModel.isLoading` is true (during mosque fetch), the favorites screen shows a spinner even if favorites are already loaded from storage.
- **Root Cause:** `favoriteMosques` correctly stores favorites but the screen checks `viewModel.mosques` filtered by `favoriteIds`, so if mosques list is empty during initial load, no favorites show.
- **Fix:** Use `viewModel.favoriteMosques` (which is pre-filtered) or load favorites from repository directly.

#### Issue 13: `PrayerTimesScreen` — Not Reachable From Main Navigation
- **Files:** `lib/ui/screens/prayer_times/prayer_times_screen.dart`
- **Severity:** MEDIUM
- **Problem:** The Prayer Times screen exists and works, but is not accessible from the bottom navigation bar. The bottom nav has Map, Search, Saved, Profile. Prayer Times is mentioned in design and features but has no navigation entry.
- **Fix:** Add Prayer Times to navigation, or make it accessible from the Profile/Settings screen.

#### Issue 14: `withOpacity()` Deprecation Warnings
- **Files:** Multiple files
- **Severity:** LOW
- **Problem:** `Color.withOpacity()` is deprecated in Flutter 3.x. Should use `Color.withValues(alpha: x)`.
- **Fix:** Replace with `Color.withValues(alpha: ...)`.

---

## UI vs Design Reference Comparison

| Screen | Design Reference | Current State | Gap |
|--------|-----------------|---------------|-----|
| Splash | Logo + "Mosque Finder" + tagline | ✅ Matches | Minimal |
| Welcome | Single page, 2 big buttons | Multi-page PageView, small Login button | Moderate |
| Login | Mosque logo, email/password, Login btn, or Google, signup link | ✅ Mostly matches | Minor |
| Sign Up | Full Name, Email, Password, Confirm, Sign Up btn | ✅ Matches | Minor |
| Map | Search bar, filter chips, markers, bottom card | ✅ Good implementation | Minor |
| Search/Filter | Filter drawer with mosque type, distance, features | Basic filter chips | Significant |
| Mosque Details | Image header, name, tabs, call/directions/save | Map thumbnail works, no tabs | Moderate |
| Saved Mosques | Card list with image thumbnails | Card list without images | Minor |
| Prayer Times | Location card, prayer list, highlighted next | ✅ Well implemented | Minor |
| Profile | Header with avatar, settings list | ✅ Good but AppBar title wrong | Minor |
| Settings | Settings list, logout button | ✅ Good implementation | Minor |
| Empty States | Mosque illustration + message | Generic icon + message | Minor |

---

## Dependency Analysis

Current dependencies are appropriate and complete for the feature set:
- ✅ `flutter_map: 7.0.2` — Good map implementation
- ✅ `dio: 5.7.0` — HTTP client with timeout support  
- ✅ `geolocator: ^14.1.2` — Location (partially implemented)
- ✅ `shared_preferences: 2.3.3` — Local storage
- ✅ `url_launcher: 6.3.1` — External navigation
- ✅ `equatable: 2.0.7` — Value equality
- ✅ `provider: 6.1.2` — Installed but NOT used (ChangeNotifier direct)
- ❌ No Firebase/Google Sign-In packages
- ❌ No `permission_handler` for proper permission UI

---

## Missing Features (Per Design Reference)

1. **Prayer Times in Bottom Nav** — Not accessible  
2. **Real Google Sign-In** — Simulated only
3. **Real Location Permission UI** — Hardcoded switch
4. **Language Switch That Propagates** — Saves but doesn't rebuild app
5. **Theme Switch That Propagates** — Same issue
6. **Filter Drawer** (distance, features) — Not implemented, only type filter chips

---

## Files to Modify

1. `lib/main.dart` — Add global notifiers for theme/locale
2. `lib/ui/screens/onboarding/onboarding_screen.dart` — Redesign buttons
3. `lib/ui/features/mosque_discovery/views/map_screen.dart` — Fix init(), fix loading overlay
4. `lib/ui/features/mosque_discovery/view_models/mosque_view_model.dart` — Fix filter logic
5. `lib/ui/screens/auth/login_screen.dart` — Document fake auth, fix Google button
6. `lib/ui/screens/profile/profile_screen.dart` — Fix title, fix race condition, fix location switch
7. `lib/ui/screens/settings/settings_screen.dart` — Fix theme/language propagation
8. `lib/ui/screens/home/app_home.dart` — Add Prayer Times tab
9. `lib/ui/screens/favorites/favorites_screen.dart` — Fix loading state
10. `lib/ui/features/home_screen.dart` — Delete (unused)
