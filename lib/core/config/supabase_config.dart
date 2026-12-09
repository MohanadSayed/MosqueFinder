import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase connection configuration and safe client access.
///
/// Override defaults at build/run time via:
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
class SupabaseConfig {
  static const String _rawUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ohozbjmiiejmlndilqze.supabase.co',
  );

  /// Strips trailing slashes and accidental `/rest/v1` suffixes from raw URLs.
  static String normalizeUrl(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.endsWith('/rest/v1')) {
      return trimmed.substring(0, trimmed.length - '/rest/v1'.length);
    }
    return trimmed;
  }

  static String get url => normalizeUrl(_rawUrl);

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_V1Y7FUBJccu3XikkS0XMzA_PU2ClMWL',
  );

  /// Deep link / web origin used by Supabase password-recovery emails.
  static String get resetPasswordRedirectUrl =>
      kIsWeb ? Uri.base.origin : 'mosquefinder://reset-password';

  static bool get isConfigured => url.isNotEmpty && anonKey.trim().isNotEmpty;

  /// Returns the initialized [SupabaseClient], or `null` in local/test mode.
  static SupabaseClient? get clientOrNull {
    if (!isConfigured) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
}
