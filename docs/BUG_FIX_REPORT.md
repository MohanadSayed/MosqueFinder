# Mosque Finder — Bug Fix & Verification Report

**Date:** 2026-10-30  
**Status:** All Critical Issues Resolved  

---

## 1. Summary of Fixed Issues

### Issue 1: "App Doesn't Run" Root Causes
1. **Gradle JVM Memory Out-of-Memory / Stack Overflow Crash:**
   - **Root Cause:** `android/gradle.properties` was configured with `org.gradle.jvmargs=-Xmx8G -XX:MaxMetaspaceSize=4G` on a machine with 6GB total RAM. Java HotSpot VM crashed immediately on startup (`EXCEPTION_STACK_OVERFLOW` / `jvm.dll`).
   - **Fix:** Reduced `org.gradle.jvmargs` in `android/gradle.properties` to `-Xmx2048m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=256m`, enabling stable builds on machines with standard memory.
2. **Missing `Material` Ancestor Crash on Map Screen:**
   - **Root Cause:** `MapScreen` returned a raw `Stack` containing a `ChoiceChip` inside `FilterChipsRow`. In Flutter, `ChoiceChip` throws an unhandled exception (`No Material widget found`) when rendered without a `Material` ancestor widget.
   - **Fix:** Wrapped `MapScreen` in a `Scaffold(body: Stack(...))`.
3. **Compilation Error in `favorites_screen.dart`:**
   - **Root Cause:** Line 79 referenced `_AppHomeState`, which was private to `app_home.dart`, causing a compilation error.
   - **Fix:** Replaced the private state lookup with standard navigation to `AppHome`.

---

### Issue 2: Login Navigation
- **Problem:** The Login button on the welcome/onboarding screen was low-contrast text and did not match the design reference.
- **Fix:** Redesigned `OnboardingScreen` action buttons:
  - Added primary elevated button "Get Started" that routes to `AppHome`.
  - Added secondary high-visibility outlined button "Login" that routes directly to `LoginScreen`.
  - Added password visibility toggle, email & password validation, and proper routing to `RegisterScreen`.

---

### Issue 3: Infinite Loading on Map Screen
- **Problem:** When navigating to the Map screen, an opaque loading overlay blocked the entire map indefinitely if Overpass API was slow or timed out.
- **Fix:**
  - Removed full-screen blocking loader.
  - Implemented non-blocking slim top linear progress indicator.
  - The OpenStreetMap tile layer renders immediately with Egypt center coordinates (`lat: 26.8, lon: 30.8`).
  - Added cached Egyptian mosque data fallback (`_knownMosquesEgypt`) when the Overpass API is unavailable or times out.
  - Removed duplicate `init()` call from `MapScreen.initState()` to prevent redundant network requests.

---

### Issue 4: Functional Settings Screen
- **Theme Switching:** Implemented `AppSettings` notifier in `main.dart` with `_AppSettingsInheritedWidget`. Toggling Dark Mode immediately updates the `ThemeMode` across the entire application and persists via `SharedPreferences`.
- **Language Switching:** Toggling between English and Arabic immediately updates the `MaterialApp` locale and text direction (LTR / RTL), and persists in local storage.
- **Location Settings:** Connected real `geolocator` permission checks. Shows whether location access is granted and opens device app settings if permission was denied.
- **Calculation Method & Reminders:** Working dropdown for Egyptian General Authority, Muslim World League, and Umm al-Qura calculation methods.
- **Account & Logout:** Real sign-out flow with confirmation dialog, session clearing, and redirect to onboarding.
- **About & Privacy:** Dialogs with app info, data sources attribution (OpenStreetMap, AlAdhan), and privacy policy.

---

### Issue 5: Authentication Integrity
- **Problem:** Previous implementation used fake simulated sign-in that pretended to contact Google.
- **Fix:** Replaced fake Google sign-in with clear developer and user guidance dialogs detailing external Firebase configuration requirements (see `docs/AUTHENTICATION_SETUP.md`). Local email/password session management is clearly labeled as local demo mode.

---

### Issue 6: Core Feature Preservation
- **Mosque Discovery:** Real OpenStreetMap Overpass queries with fallback to Egyptian landmark mosques.
- **Prayer Times:** Preserved AlAdhan integration using Egyptian General Authority (Method 5). Added "Prayers" navigation tab to `AppHome` bottom navigation bar.
- **Favorites:** Locally persisted favorites surviving app restarts, accessible without authentication.
