# Mosque Finder — Authentication Setup & Configuration Guide

## Current State

The Mosque Finder application currently operates in **Local Demo Authentication Mode**.
- Users can sign up or sign in using any valid email address and a password of at least 6 characters.
- Session state is persisted locally on the device using `SharedPreferences`.
- Google Sign-In and Forgot Password dialogs inform the user of external setup requirements without faking third-party authentication responses.

---

## Step-by-Step Guide to Enable Production Firebase Authentication & Google Sign-In

To enable production authentication with Google Sign-In on Android, iOS, and Web, follow these steps:

### 1. Create a Firebase Project
1. Go to the [Firebase Console](https://console.firebase.google.com/).
2. Click **Add Project** and name it `mosquefinder-app` (or your preferred name).
3. Disable Google Analytics if not needed, then click **Create Project**.

### 2. Enable Authentication Providers
1. In the Firebase Console, go to **Build > Authentication > Sign-in method**.
2. Enable **Email/Password**.
3. Enable **Google**.
   - Provide a project support email.
   - Save the configuration.

### 3. Add Android App to Firebase
1. Click **Add App** and select the **Android** icon.
2. Enter the Package Name:
   ```
   com.example.mosquefinder_app
   ```
   *(Defined in `android/app/build.gradle.kts`)*
3. Obtain your debug SHA-1 and SHA-256 fingerprints by running:
   ```powershell
   cd android
   ./gradlew signingReport
   ```
4. Enter both SHA-1 and SHA-256 certificate fingerprints in Firebase. **This is required for Google Sign-In to function on Android.**
5. Download `google-services.json` and place it in:
   ```
   android/app/google-services.json
   ```

### 4. Configure Android Build Files
In `android/build.gradle.kts`, add the Google services plugin dependency:
```kotlin
plugins {
    id("com.google.gms.google-services") version "4.4.2" apply false
}
```
In `android/app/build.gradle.kts`, apply the plugin:
```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}
```

### 5. Add Flutter Firebase Dependencies
Add the official FlutterFire packages to `pubspec.yaml`:
```yaml
dependencies:
  firebase_core: ^3.10.0
  firebase_auth: ^5.4.0
  google_sign_in: ^6.2.2
```
Then run:
```bash
flutter pub get
```

### 6. Initialize Firebase in `main.dart`
```dart
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  final prefs = await SharedPreferences.getInstance();
  runApp(MosqueFinderApp(prefs: prefs));
}
```

### 7. Connect `login_screen.dart` to Real Firebase Auth
Replace `_handleLogin()` in `lib/ui/screens/auth/login_screen.dart`:
```dart
final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
  email: _emailController.text.trim(),
  password: _passwordController.text,
);
final user = credential.user;
if (user != null) {
  final session = UserSession(
    name: user.displayName ?? user.email!.split('@').first,
    email: user.email!,
    isLoggedIn: true,
    photoUrl: user.photoURL,
    provider: 'Email',
  );
  await _sessionService.setSession(session);
}
```

Replace `_handleGoogleSignIn()` in `lib/ui/screens/auth/login_screen.dart`:
```dart
final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
if (googleUser == null) return; // User cancelled

final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
final AuthCredential credential = GoogleAuthProvider.credential(
  accessToken: googleAuth.accessToken,
  idToken: googleAuth.idToken,
);

final UserCredential userCredential =
    await FirebaseAuth.instance.signInWithCredential(credential);
final User? user = userCredential.user;

if (user != null) {
  final session = UserSession.google(
    name: user.displayName ?? 'Google User',
    email: user.email ?? '',
    photoUrl: user.photoURL,
  );
  await _sessionService.setSession(session);
}
```
