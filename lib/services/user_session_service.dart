import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mosquefinder_app/core/config/supabase_config.dart';
import 'package:mosquefinder_app/domain/entities/user_session.dart';

class AuthResult {
  final bool success;
  final String? errorMessage;
  final bool requiresEmailConfirmation;
  final UserSession? session;

  const AuthResult({
    required this.success,
    this.errorMessage,
    this.requiresEmailConfirmation = false,
    this.session,
  });
}

class UserSessionService {
  final SharedPreferences _prefs;
  static const _keyUserId = 'user_id';
  static const _keyName = 'user_name';
  static const _keyEmail = 'user_email';
  static const _keyLoggedIn = 'user_logged_in';
  static const _keyPhotoUrl = 'user_photo_url';
  static const _keyProvider = 'user_provider';

  UserSessionService(this._prefs);

  bool get isCloudEnabled => SupabaseConfig.isConfigured && _supabaseClient != null;

  SupabaseClient? get _supabaseClient {
    if (!SupabaseConfig.isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String _sanitizeEmail(String email) =>
      email.trim().toLowerCase().replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');

  Future<UserSession> getSession() async {
    final client = _supabaseClient;
    if (client != null) {
      final user = client.auth.currentUser;
      if (user == null) {
        await _clearActivePrefsOnly();
        return UserSession.guest();
      }
      return _syncProfileFromSupabase(client, user);
    }

    final loggedIn = _prefs.getBool(_keyLoggedIn) ?? false;
    if (!loggedIn) return UserSession.guest();
    return UserSession(
      userId: _prefs.getString(_keyUserId),
      name: _prefs.getString(_keyName) ?? 'User',
      email: _prefs.getString(_keyEmail) ?? '',
      isLoggedIn: true,
      photoUrl: _prefs.getString(_keyPhotoUrl),
      provider: _prefs.getString(_keyProvider) ?? 'Email',
    );
  }

  Future<UserSession> _syncProfileFromSupabase(
    SupabaseClient client,
    User user,
  ) async {
    final email = (user.email ?? _prefs.getString(_keyEmail) ?? '').trim();
    final metaName = user.userMetadata?['full_name']?.toString();
    final metaAvatar = user.userMetadata?['avatar_url']?.toString();
    var name = (metaName != null && metaName.isNotEmpty)
        ? metaName
        : (email.isNotEmpty ? email.split('@').first : 'User');
    var photoUrl = metaAvatar;
    var provider = 'Email';

    try {
      final profile = await client
          .from('profiles')
          .select('full_name, avatar_url, provider')
          .eq('id', user.id)
          .maybeSingle();

      if (profile != null) {
        final dbName = profile['full_name']?.toString() ?? '';
        if (dbName.isNotEmpty) name = dbName;
        final dbAvatar = profile['avatar_url']?.toString();
        if (dbAvatar != null && dbAvatar.isNotEmpty) photoUrl = dbAvatar;
        final dbProvider = profile['provider']?.toString();
        if (dbProvider != null && dbProvider.isNotEmpty) provider = dbProvider;
      } else {
        await _upsertProfileRow(
          client,
          userId: user.id,
          email: email,
          fullName: name,
          avatarUrl: photoUrl,
          provider: provider,
        );
      }
    } catch (_) {
      // Offline or transient DB error: fall back to cached local photo/name
      final cachedEmail = _prefs.getString(_keyEmail);
      if (cachedEmail == email) {
        final cachedName = _prefs.getString(_keyName);
        if (cachedName != null && cachedName.isNotEmpty) name = cachedName;
        photoUrl ??= _prefs.getString(_keyPhotoUrl);
      }
    }

    final session = UserSession(
      userId: user.id,
      name: name,
      email: email,
      isLoggedIn: true,
      photoUrl: photoUrl,
      provider: provider,
    );
    await setSession(session);
    return session;
  }

  Future<void> _upsertProfileRow(
    SupabaseClient client, {
    required String userId,
    required String email,
    required String fullName,
    String? avatarUrl,
    String provider = 'Email',
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await client.from('profiles').upsert({
      'id': userId,
      'email': email,
      'full_name': fullName,
      'avatar_url': ?avatarUrl,
      'provider': provider,
      'last_login_at': now,
      'updated_at': now,
    }, onConflict: 'id');
  }

  Future<void> setSession(UserSession session) async {
    await _prefs.setBool(_keyLoggedIn, session.isLoggedIn);
    if (session.isLoggedIn) {
      if (session.userId != null) {
        await _prefs.setString(_keyUserId, session.userId!);
      } else {
        await _prefs.remove(_keyUserId);
      }
      await _prefs.setString(_keyName, session.name);
      await _prefs.setString(_keyEmail, session.email);
      if (session.photoUrl != null) {
        await _prefs.setString(_keyPhotoUrl, session.photoUrl!);
      } else {
        await _prefs.remove(_keyPhotoUrl);
      }
      if (session.provider != null) {
        await _prefs.setString(_keyProvider, session.provider!);
      } else {
        await _prefs.remove(_keyProvider);
      }
    }
  }

  Future<AuthResult> registerWithResult({
    required String name,
    required String email,
    required String password,
    Uint8List? avatarBytes,
    String avatarExtension = 'jpg',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();
    final client = _supabaseClient;

    if (client != null) {
      try {
        final response = await client.auth.signUp(
          email: cleanEmail,
          password: password,
          data: {'full_name': cleanName},
        );

        final user = response.user;
        if (user == null) {
          return const AuthResult(
            success: false,
            errorMessage: 'Could not create account. Please try again.',
          );
        }

        if (response.session == null) {
          return const AuthResult(
            success: true,
            requiresEmailConfirmation: true,
          );
        }

        String? avatarUrl;
        if (avatarBytes != null) {
          try {
            avatarUrl = await _uploadAvatarToSupabase(
              client,
              user.id,
              avatarBytes,
              ext: avatarExtension,
            );
            if (avatarUrl != null) {
              await client.auth.updateUser(
                UserAttributes(data: {'avatar_url': avatarUrl}),
              );
            }
          } catch (_) {
            // Keep registration succeeding even if avatar upload fails;
            // user can upload/update their photo later from Profile.
          }
        }

        try {
          await _upsertProfileRow(
            client,
            userId: user.id,
            email: cleanEmail,
            fullName: cleanName,
            avatarUrl: avatarUrl,
          );
        } catch (_) {
          // handle_new_user trigger already creates the base profile row.
        }

        final session = UserSession(
          userId: user.id,
          name: cleanName,
          email: cleanEmail,
          isLoggedIn: true,
          photoUrl: avatarUrl,
          provider: 'Email',
        );
        await setSession(session);
        return AuthResult(success: true, session: session);
      } on AuthException catch (e) {
        return AuthResult(success: false, errorMessage: e.message);
      } catch (e) {
        return AuthResult(
          success: false,
          errorMessage: 'Registration failed. Please check your internet connection.',
        );
      }
    }

    // Local fallback mode (when Supabase keys are not yet configured)
    final sanitized = _sanitizeEmail(cleanEmail);
    await _prefs.setString('account_pwd_$cleanEmail', password);
    await _prefs.setString('account_name_$cleanEmail', cleanName);
    String? photoDataUri;
    if (avatarBytes != null) {
      photoDataUri = _encodeDataUri(avatarBytes, avatarExtension);
      await _prefs.setString('account_photo_$sanitized', photoDataUri);
    } else {
      photoDataUri = _prefs.getString('account_photo_$sanitized');
    }

    final session = UserSession(
      userId: sanitized,
      name: cleanName,
      email: cleanEmail,
      isLoggedIn: true,
      photoUrl: photoDataUri,
      provider: 'Email',
    );
    await setSession(session);
    return AuthResult(success: true, session: session);
  }

  Future<AuthResult> signInWithResult({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final client = _supabaseClient;

    if (client != null) {
      try {
        final response = await client.auth.signInWithPassword(
          email: cleanEmail,
          password: password,
        );
        final user = response.user;
        if (user == null) {
          return const AuthResult(
            success: false,
            errorMessage: 'Invalid email or password.',
          );
        }

        final session = await _syncProfileFromSupabase(client, user);
        try {
          await client.from('profiles').update({
            'last_login_at': DateTime.now().toUtc().toIso8601String(),
          }).eq('id', user.id);
        } catch (_) {}

        return AuthResult(success: true, session: session);
      } on AuthException catch (e) {
        return AuthResult(success: false, errorMessage: e.message);
      } catch (_) {
        return const AuthResult(
          success: false,
          errorMessage: 'Sign in failed. Please check your internet connection.',
        );
      }
    }

    // Local fallback mode
    final storedPwd = _prefs.getString('account_pwd_$cleanEmail');
    if (storedPwd == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'No account found for this email. Please sign up first.',
      );
    }
    if (storedPwd != password) {
      return const AuthResult(
        success: false,
        errorMessage: 'Incorrect password for this account. Please try again.',
      );
    }

    final sanitized = _sanitizeEmail(cleanEmail);
    final name =
        _prefs.getString('account_name_$cleanEmail') ??
        cleanEmail.split('@').first;
    final photoUrl = _prefs.getString('account_photo_$sanitized');
    final session = UserSession(
      userId: sanitized,
      name: name,
      email: cleanEmail,
      isLoggedIn: true,
      photoUrl: photoUrl,
      provider: 'Email',
    );
    await setSession(session);
    return AuthResult(success: true, session: session);
  }

  Future<UserSession?> updateProfilePhoto(
    Uint8List bytes, {
    String extension = 'jpg',
  }) async {
    final current = await getSession();
    if (!current.isLoggedIn) return null;

    final client = _supabaseClient;
    if (client != null && client.auth.currentUser != null) {
      final user = client.auth.currentUser!;
      final publicUrl = await _uploadAvatarToSupabase(
        client,
        user.id,
        bytes,
        ext: extension,
      );
      if (publicUrl == null) return null;

      await client.from('profiles').upsert({
        'id': user.id,
        'email': current.email,
        'full_name': current.name,
        'avatar_url': publicUrl,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'id');

      await client.auth.updateUser(
        UserAttributes(data: {'avatar_url': publicUrl}),
      );

      final updated = current.copyWith(photoUrl: publicUrl);
      await setSession(updated);
      return updated;
    }

    final dataUri = _encodeDataUri(bytes, extension);
    final sanitized = _sanitizeEmail(current.email);
    await _prefs.setString('account_photo_$sanitized', dataUri);
    final updated = current.copyWith(photoUrl: dataUri);
    await setSession(updated);
    return updated;
  }

  Future<UserSession?> updateProfileName(String newName) async {
    final cleanName = newName.trim();
    if (cleanName.isEmpty) return null;
    final current = await getSession();
    if (!current.isLoggedIn) return null;

    final client = _supabaseClient;
    if (client != null && client.auth.currentUser != null) {
      final user = client.auth.currentUser!;
      await client.from('profiles').upsert({
        'id': user.id,
        'email': current.email,
        'full_name': cleanName,
        'avatar_url': ?current.photoUrl,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'id');
      await client.auth.updateUser(
        UserAttributes(data: {'full_name': cleanName}),
      );
    } else {
      await _prefs.setString(
        'account_name_${current.email.trim().toLowerCase()}',
        cleanName,
      );
    }

    final updated = current.copyWith(name: cleanName);
    await setSession(updated);
    return updated;
  }

  static bool isRecoveryUriInput(String raw) {
    final trimmed = raw.trim();
    return trimmed.contains('://') ||
        trimmed.contains('code=') ||
        trimmed.contains('access_token=') ||
        trimmed.contains('token_hash=');
  }

  Future<AuthResult> resetPassword(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    final client = _supabaseClient;
    if (client == null) {
      return const AuthResult(
        success: false,
        errorMessage:
            'Cloud database is not configured yet. Please re-register locally or configure Supabase.',
      );
    }

    try {
      await client.auth.resetPasswordForEmail(
        cleanEmail,
        redirectTo: SupabaseConfig.resetPasswordRedirectUrl,
      );
      return const AuthResult(success: true);
    } on AuthException catch (e) {
      return AuthResult(success: false, errorMessage: e.message);
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'Failed to send password reset email.',
      );
    }
  }

  /// Verifies either a pasted recovery redirect URL (`?code=...` / `#access_token=...`)
  /// or a 6-digit / token OTP recovery code so password reset works even if browser
  /// redirection was blocked or manual entry is used.
  Future<AuthResult> verifyRecoveryInput({
    required String email,
    required String input,
  }) async {
    final cleanInput = input.trim();
    if (cleanInput.isEmpty) {
      return const AuthResult(
        success: false,
        errorMessage: 'Please enter the reset code or paste the link.',
      );
    }

    final client = _supabaseClient;
    if (client == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'Cloud database is not configured yet.',
      );
    }

    try {
      if (isRecoveryUriInput(cleanInput)) {
        final uri = Uri.tryParse(cleanInput);
        if (uri == null) {
          return const AuthResult(
            success: false,
            errorMessage: 'Invalid recovery link format.',
          );
        }

        final fragmentParams = uri.fragment.isNotEmpty
            ? Uri.splitQueryString(uri.fragment)
            : const <String, String>{};
        final urlError =
            uri.queryParameters['error_description'] ??
            fragmentParams['error_description'];
        if (urlError != null && urlError.isNotEmpty) {
          return AuthResult(
            success: false,
            errorMessage: Uri.decodeComponent(urlError.replaceAll('+', ' ')),
          );
        }

        await client.auth.getSessionFromUrl(uri);
      } else {
        final cleanEmail = email.trim().toLowerCase();
        if (cleanEmail.isEmpty) {
          return const AuthResult(
            success: false,
            errorMessage: 'Email is required to verify a reset code.',
          );
        }
        await client.auth.verifyOTP(
          email: cleanEmail,
          token: cleanInput,
          type: OtpType.recovery,
        );
      }

      final session = await getSession();
      if (!session.isLoggedIn) {
        return const AuthResult(
          success: false,
          errorMessage: 'Could not verify reset link or code.',
        );
      }
      return AuthResult(success: true, session: session);
    } on AuthException catch (e) {
      return AuthResult(success: false, errorMessage: e.message);
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'Invalid or expired reset link/code. Please request a new email.',
      );
    }
  }

  /// Sets a new password for the currently authenticated recovery session.
  Future<AuthResult> updatePassword(String newPassword) async {
    if (newPassword.length < 6) {
      return const AuthResult(
        success: false,
        errorMessage: 'Password must be at least 6 characters.',
      );
    }

    final client = _supabaseClient;
    if (client == null || client.auth.currentUser == null) {
      return const AuthResult(
        success: false,
        errorMessage: 'Your reset session has expired. Please request a new email.',
      );
    }

    try {
      await client.auth.updateUser(UserAttributes(password: newPassword));
      final session = await getSession();
      return AuthResult(success: true, session: session);
    } on AuthException catch (e) {
      return AuthResult(success: false, errorMessage: e.message);
    } catch (_) {
      return const AuthResult(
        success: false,
        errorMessage: 'Failed to update password. Please try again.',
      );
    }
  }

  Future<String?> _uploadAvatarToSupabase(
    SupabaseClient client,
    String userId,
    Uint8List bytes, {
    String ext = 'jpg',
  }) async {
    final normalizedExt = ext.toLowerCase().replaceAll('.', '');
    final safeExt = normalizedExt == 'png' ? 'png' : 'jpg';
    final path = '$userId/avatar.$safeExt';
    final mimeType = safeExt == 'png' ? 'image/png' : 'image/jpeg';

    await client.storage.from('avatars').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(
        upsert: true,
        contentType: mimeType,
      ),
    );

    final baseUrl = client.storage.from('avatars').getPublicUrl(path);
    return '$baseUrl?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  String _encodeDataUri(Uint8List bytes, String ext) {
    final mime = ext.toLowerCase().contains('png') ? 'image/png' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  /// Backward-compatible wrapper for registration.
  Future<bool> registerAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await registerWithResult(
      name: name,
      email: email,
      password: password,
    );
    return result.success;
  }

  /// Backward-compatible wrapper for authentication.
  Future<bool> authenticate({
    required String email,
    required String password,
  }) async {
    final result = await signInWithResult(email: email, password: password);
    return result.success;
  }

  Future<void> clearSession() async {
    final client = _supabaseClient;
    if (client != null) {
      try {
        await client.auth.signOut();
      } catch (_) {}
    }
    await _clearActivePrefsOnly();
  }

  Future<void> _clearActivePrefsOnly() async {
    await _prefs.setBool(_keyLoggedIn, false);
    await _prefs.remove(_keyUserId);
    await _prefs.remove(_keyName);
    await _prefs.remove(_keyEmail);
    await _prefs.remove(_keyPhotoUrl);
    await _prefs.remove(_keyProvider);
  }

  /// Check if there is an active session without loading full object
  bool get isLoggedIn {
    final client = _supabaseClient;
    if (client != null) {
      return client.auth.currentUser != null;
    }
    return _prefs.getBool(_keyLoggedIn) ?? false;
  }
}
